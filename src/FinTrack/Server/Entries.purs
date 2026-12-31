-- | Entries of the sheet: what came in and what went out.
module FinTrack.Server.Entries
  ( AccountFilter(..)
  , BalancePoint
  , Direction(..)
  , Entry
  , EntryRow
  , Filter
  , Found
  , Installment
  , Movement
  , MovementRow
  , Sheet
  , Spent
  , Summary
  , TagTotal
  , Transaction
  , TransactionRow
  , accountFilterCode
  , assign
  , clear
  , create
  , directionCode
  , directionCodec
  , directionOf
  , directions
  , entryCodec
  , entryOf
  , entryProps
  , everything
  , foundCodec
  , isFiltering
  , movementOf
  , movementProps
  , recategorize
  , remove
  , restore
  , search
  , sheet
  , sheetCodec
  , spentCodec
  , statementEntries
  , summaryCodec
  , transactionCodec
  , update
  ) where

import Prelude

import Data.Array as Array
import Data.Codec ((~))
import Data.Codec.Argonaut (JPropCodec, JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Maybe (Maybe(..))
import Data.Tuple (Tuple(..))
import FinTrack.Server.Codec (enumeration, optional, orElse, required)
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import FinTrack.Value.Calendar (Day, Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (AccountId, CategoryId, EntryId, PlanId, RequestKey)
import FinTrack.Value.Id as Id
import FinTrack.Value.Share (Share)
import FinTrack.Value.Share as Share
import Record as Record

-- | Whether money goes out or comes in.
data Direction = Expense | Income

derive instance Eq Direction
derive instance Ord Direction

-- | Both directions, the usual one first.
directions :: Array Direction
directions = [ Expense, Income ]

-- | The code that the services use.
directionCode :: Direction -> String
directionCode = case _ of
  Expense -> "saida"
  Income -> "entrada"

directionOf :: String -> Maybe Direction
directionOf code = Array.find ((_ == code) <<< directionCode) directions

directionCodec :: JsonCodec Direction
directionCodec = enumeration "Direction" directions directionCode

type MovementRow rest =
  ( description :: String
  , category :: CategoryId
  , direction :: Direction
  , amount :: Cents
  , note :: String
  , account :: Maybe AccountId
  | rest
  )

-- | Money that moves, whenever that happens.
type Movement = Record (MovementRow ())

type EntryRow rest = MovementRow (date :: Day | rest)

-- | Money that moves on a day.
type Entry = Record (EntryRow ())

-- | One part of a purchase split over months.
type Installment = { plan :: PlanId, number :: Int, count :: Int }

type TransactionRow rest =
  EntryRow
    ( id :: EntryId
    , installment :: Maybe Installment
    , hasReceipt :: Boolean
    , hasCoupon :: Boolean
    | rest
    )

-- | An entry that is recorded.
type Transaction = Record (TransactionRow ())

-- | What a group of entries adds up to.
type Summary = { income :: Cents, expense :: Cents, balance :: Cents, spendingRate :: Share }

-- | What went to a category.
type Spent = { category :: CategoryId, total :: Cents, share :: Share }

-- | What the entries with a tag add up to.
type TagTotal = { tag :: String, count :: Int, income :: Cents, expense :: Cents }

-- | How much there was at the end of a day.
type BalancePoint = { date :: Day, balance :: Cents }

-- | A month. The entries are the ones of the filter; everything else is of the whole
-- | month.
type Sheet =
  { month :: Month
  , closed :: Boolean
  , transactions :: Array Transaction
  , count :: Int
  , summary :: Summary
  , spending :: Array Spent
  , tags :: Array TagTotal
  , balance :: Array BalancePoint
  }

-- | Entries of any month. The count is of all of them, also of the ones left out.
type Found = { transactions :: Array Transaction, count :: Int, summary :: Summary }

-- | Whose entries to look for.
data AccountFilter = AnyAccount | WithoutAccount | OfAccount AccountId

derive instance Eq AccountFilter
derive instance Ord AccountFilter

-- | What to look for.
type Filter =
  { search :: String
  , tag :: String
  , account :: AccountFilter
  , category :: Maybe CategoryId
  , direction :: Maybe Direction
  , from :: Maybe Day
  , to :: Maybe Day
  }

-- | The filter that leaves nothing out.
everything :: Filter
everything =
  { search: ""
  , tag: ""
  , account: AnyAccount
  , category: Nothing
  , direction: Nothing
  , from: Nothing
  , to: Nothing
  }

isFiltering :: Filter -> Boolean
isFiltering = (_ /= everything)

-- | The code of a choice of account, empty for any of them.
accountFilterCode :: AccountFilter -> String
accountFilterCode = case _ of
  AnyAccount -> ""
  WithoutAccount -> "none"
  OfAccount account -> Id.toText account

-- | Reads a month.
sheet :: { month :: Month, filter :: Filter } -> Request Sheet
sheet { month, filter } = Http.get (Http.withQuery "/transactions" query) sheetCodec
  where
  query = Array.cons (Tuple "month" (Calendar.monthText month)) (filterQuery filter)

-- | Looks for entries in every month.
search :: Filter -> Request Found
search filter = Http.get (Http.withQuery "/transactions/search" (filterQuery filter)) foundCodec

-- | Reads the entries of a statement of a credit card.
statementEntries :: { card :: AccountId, closesOn :: Day } -> Request Found
statementEntries { card, closesOn } =
  Http.get ("/accounts/" <> Id.toText card <> "/statements/" <> Calendar.dayText closesOn) foundCodec

filterQuery :: Filter -> Array (Tuple String String)
filterQuery filter = Array.filter (\(Tuple _ value) -> value /= "")
  [ Tuple "search" filter.search
  , Tuple "tag" filter.tag
  , Tuple "account" (accountFilterCode filter.account)
  , Tuple "category" (orEmpty Id.toText filter.category)
  , Tuple "direction" (orEmpty directionCode filter.direction)
  , Tuple "from" (orEmpty Calendar.dayText filter.from)
  , Tuple "to" (orEmpty Calendar.dayText filter.to)
  ]
  where
  orEmpty :: forall value. (value -> String) -> Maybe value -> String
  orEmpty write = case _ of
    Just value -> write value
    Nothing -> ""

-- | Records an entry, and tells its identifier.
create :: RequestKey -> Entry -> Request EntryId
create key entry = Http.ask Post "/transactions" (Http.once key (body entryCodec entry)) idCodec
  where
  idCodec = Codec.object "Entry" (required "id" Id.codec)

update :: EntryId -> Entry -> Request Unit
update id entry = Http.send Put ("/transactions/" <> Id.toText id) (body entryCodec entry)

-- | Changes the category of several entries.
recategorize :: CategoryId -> Array EntryId -> Request Unit
recategorize category ids =
  Http.send Post "/transactions/category" (body codec { ids, category })
  where
  codec = Codec.object "Recategorization" ado
    ids <- _.ids ~ required "ids" (Codec.array Id.codec)
    category <- _.category ~ required "category" Id.codec
    in { ids, category }

-- | Puts several entries in an account, or takes them out of any.
assign :: Maybe AccountId -> Array EntryId -> Request Unit
assign account ids = Http.send Post "/transactions/account" (body codec { ids, account })
  where
  codec = Codec.object "Assignment" ado
    ids <- _.ids ~ required "ids" (Codec.array Id.codec)
    account <- _.account ~ optional "account" Id.codec
    in { ids, account }

remove :: Array EntryId -> Request Unit
remove = Http.send Post "/transactions/delete" <<< body idsCodec

-- | Takes back entries that were removed.
restore :: Array EntryId -> Request Unit
restore = Http.send Post "/transactions/restore" <<< body idsCodec

-- | Removes every entry of the open months.
clear :: Request Unit
clear = Http.send Delete "/transactions" Http.noBody

body :: forall value. JsonCodec value -> value -> Http.Payload
body codec = Http.jsonBody <<< Codec.encode codec

idsCodec :: JsonCodec (Array EntryId)
idsCodec = Codec.object "Entries" (required "ids" (Codec.array Id.codec))

-- | Leaves only what a movement has.
movementOf :: forall rest. Record (MovementRow rest) -> Movement
movementOf { description, category, direction, amount, note, account } =
  { description, category, direction, amount, note, account }

-- | The properties of a movement, which other values have too.
movementProps :: JPropCodec Movement
movementProps = ado
  description <- _.description ~ required "description" Codec.string
  category <- _.category ~ required "category" Id.codec
  direction <- _.direction ~ required "direction" directionCodec
  amount <- _.amount ~ required "amount_cents" Cents.codec
  note <- _.note ~ required "note" Codec.string
  account <- _.account ~ optional "account" Id.codec
  in { description, category, direction, amount, note, account }

-- | Leaves only what an entry has.
entryOf :: forall rest. Record (EntryRow rest) -> Entry
entryOf entry = Record.merge (movementOf entry) { date: entry.date }

-- | The properties of an entry, which other values have too.
entryProps :: JPropCodec Entry
entryProps = ado
  movement <- movementOf ~ movementProps
  date <- _.date ~ required "date" Calendar.dayCodec
  in Record.merge movement { date }

entryCodec :: JsonCodec Entry
entryCodec = Codec.object "Entry" entryProps

transactionCodec :: JsonCodec Transaction
transactionCodec = Codec.object "Transaction" ado
  entry <- entryOf ~ entryProps
  id <- _.id ~ required "id" Id.codec
  installment <- _.installment ~ optional "installment" installmentCodec
  hasReceipt <- _.hasReceipt ~ orElse false (optional "has_receipt" Codec.boolean)
  hasCoupon <- _.hasCoupon ~ orElse false (optional "has_coupon" Codec.boolean)
  in Record.merge entry { id, installment, hasReceipt, hasCoupon }

installmentCodec :: JsonCodec Installment
installmentCodec = Codec.object "Installment" ado
  plan <- _.plan ~ required "plan_id" Id.codec
  number <- _.number ~ required "number" Codec.int
  count <- _.count ~ required "count" Codec.int
  in { plan, number, count }

summaryCodec :: JsonCodec Summary
summaryCodec = Codec.object "Summary" ado
  income <- _.income ~ required "income_cents" Cents.codec
  expense <- _.expense ~ required "expense_cents" Cents.codec
  balance <- _.balance ~ required "balance_cents" Cents.codec
  spendingRate <- _.spendingRate ~ required "spending_rate_bp" Share.codec
  in { income, expense, balance, spendingRate }

spentCodec :: JsonCodec Spent
spentCodec = Codec.object "Spent" ado
  category <- _.category ~ required "category" Id.codec
  total <- _.total ~ required "total_cents" Cents.codec
  share <- _.share ~ required "share_bp" Share.codec
  in { category, total, share }

tagCodec :: JsonCodec TagTotal
tagCodec = Codec.object "Tag" ado
  tag <- _.tag ~ required "tag" Codec.string
  count <- _.count ~ required "count" Codec.int
  income <- _.income ~ required "income_cents" Cents.codec
  expense <- _.expense ~ required "expense_cents" Cents.codec
  in { tag, count, income, expense }

balanceCodec :: JsonCodec BalancePoint
balanceCodec = Codec.object "Balance" ado
  date <- _.date ~ required "date" Calendar.dayCodec
  balance <- _.balance ~ required "balance_cents" Cents.codec
  in { date, balance }

sheetCodec :: JsonCodec Sheet
sheetCodec = Codec.object "Sheet" ado
  month <- _.month ~ required "month" Calendar.monthCodec
  closed <- _.closed ~ required "closed" Codec.boolean
  transactions <- _.transactions ~ required "transactions" (Codec.array transactionCodec)
  count <- _.count ~ required "count" Codec.int
  summary <- _.summary ~ required "summary" summaryCodec
  spending <- _.spending ~ required "spending" (Codec.array spentCodec)
  tags <- _.tags ~ required "tags" (Codec.array tagCodec)
  balance <- _.balance ~ required "balance" (Codec.array balanceCodec)
  in { month, closed, transactions, count, summary, spending, tags, balance }

foundCodec :: JsonCodec Found
foundCodec = Codec.object "Found" ado
  transactions <- _.transactions ~ required "transactions" (Codec.array transactionCodec)
  count <- _.count ~ required "count" Codec.int
  summary <- _.summary ~ required "summary" summaryCodec
  in { transactions, count, summary }
