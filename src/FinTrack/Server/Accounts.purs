-- | Accounts, the statements of the cards and the transfers between accounts.
module FinTrack.Server.Accounts
  ( Account
  , AccountInput
  , AccountRow
  , Card
  , Statement
  , Transfer
  , TransferInput
  , TransferRow
  , accounts
  , accountsCodec
  , create
  , createTransfer
  , remove
  , removeTransfer
  , statements
  , statementsCodec
  , transfers
  , transfersCodec
  , update
  , updateTransfer
  ) where

import Prelude

import Data.Codec ((~))
import Data.Codec.Argonaut (JPropCodec, JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Maybe (Maybe)
import FinTrack.Server.Codec (optional, orElse, required)
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (AccountId, RequestKey, TransferId)
import FinTrack.Value.Id as Id
import Record as Record

-- | The days of the month when a statement closes and when it is due.
type Card = { closingDay :: Int, dueDay :: Int }

type AccountRow rest = (name :: String, initial :: Cents, card :: Maybe Card | rest)

-- | What a person tells about an account.
type AccountInput = Record (AccountRow ())

-- | A place where money is kept. A removed one still names its old entries.
type Account = Record (AccountRow (id :: AccountId, removed :: Boolean, balance :: Cents))

-- | A statement of a credit card.
type Statement =
  { closesOn :: Day
  , dueOn :: Day
  , count :: Int
  , amount :: Cents
  , remaining :: Cents
  , scheduled :: Cents -- ^ payments with a day that has not come yet
  , carried :: Cents -- ^ debt from before the first statement of the list, which has it
  , payable :: Cents
  , closed :: Boolean
  }

type TransferRow rest =
  ( from :: AccountId
  , to :: AccountId
  , amount :: Cents
  , date :: Day
  , note :: String
  | rest
  )

-- | What a person tells about a transfer.
type TransferInput = Record (TransferRow ())

-- | Money that went from an account to another one.
type Transfer = Record (TransferRow (id :: TransferId))

accounts :: Request (Array Account)
accounts = Http.get "/accounts" accountsCodec

-- | Creates an account, and tells its identifier.
create :: AccountInput -> Request AccountId
create input = Http.ask Post "/accounts" (Http.jsonBody (Codec.encode inputCodec input)) idCodec
  where
  idCodec = Codec.object "Account" (required "id" Id.codec)

update :: AccountId -> AccountInput -> Request Unit
update id = Http.send Put (accountPath id) <<< Http.jsonBody <<< Codec.encode inputCodec

remove :: AccountId -> Request Unit
remove id = Http.send Delete (accountPath id) Http.noBody

-- | The statements of a card, the oldest first.
statements :: AccountId -> Request (Array Statement)
statements card = Http.get (accountPath card <> "/statements") statementsCodec

transfers :: Request (Array Transfer)
transfers = Http.get "/transfers" transfersCodec

createTransfer :: RequestKey -> TransferInput -> Request Unit
createTransfer key =
  Http.send Post "/transfers" <<< Http.once key <<< Http.jsonBody <<< Codec.encode transferInputCodec

updateTransfer :: TransferId -> TransferInput -> Request Unit
updateTransfer id = Http.send Put (transferPath id) <<< Http.jsonBody <<< Codec.encode transferInputCodec

removeTransfer :: TransferId -> Request Unit
removeTransfer id = Http.send Delete (transferPath id) Http.noBody

accountPath :: AccountId -> String
accountPath id = "/accounts/" <> Id.toText id

transferPath :: TransferId -> String
transferPath id = "/transfers/" <> Id.toText id

inputOf :: forall rest. Record (AccountRow rest) -> AccountInput
inputOf { name, initial, card } = { name, initial, card }

inputProps :: JPropCodec AccountInput
inputProps = ado
  name <- _.name ~ required "name" Codec.string
  initial <- _.initial ~ required "initial_cents" Cents.codec
  card <- _.card ~ optional "card" cardCodec
  in { name, initial, card }

inputCodec :: JsonCodec AccountInput
inputCodec = Codec.object "Account" inputProps

accountsCodec :: JsonCodec (Array Account)
accountsCodec = Codec.array $ Codec.object "Account" ado
  input <- inputOf ~ inputProps
  id <- _.id ~ required "id" Id.codec
  removed <- _.removed ~ required "removed" Codec.boolean
  balance <- _.balance ~ required "balance_cents" Cents.codec
  in Record.merge input { id, removed, balance }

cardCodec :: JsonCodec Card
cardCodec = Codec.object "Card" ado
  closingDay <- _.closingDay ~ required "closing_day" Codec.int
  dueDay <- _.dueDay ~ required "due_day" Codec.int
  in { closingDay, dueDay }

statementsCodec :: JsonCodec (Array Statement)
statementsCodec = Codec.array $ Codec.object "Statement" ado
  closesOn <- _.closesOn ~ required "closes_on" Calendar.dayCodec
  dueOn <- _.dueOn ~ required "due_on" Calendar.dayCodec
  count <- _.count ~ required "count" Codec.int
  amount <- _.amount ~ required "amount_cents" Cents.codec
  remaining <- _.remaining ~ required "remaining_cents" Cents.codec
  scheduled <- _.scheduled ~ orElse Cents.zero (optional "scheduled_cents" Cents.codec)
  carried <- _.carried ~ orElse Cents.zero (optional "carried_cents" Cents.codec)
  payable <- _.payable ~ orElse Cents.zero (optional "payable_cents" Cents.codec)
  closed <- _.closed ~ required "closed" Codec.boolean
  in { closesOn, dueOn, count, amount, remaining, scheduled, carried, payable, closed }

transferOf :: forall rest. Record (TransferRow rest) -> TransferInput
transferOf { from, to, amount, date, note } = { from, to, amount, date, note }

transferProps :: JPropCodec TransferInput
transferProps = ado
  from <- _.from ~ required "from" Id.codec
  to <- _.to ~ required "to" Id.codec
  amount <- _.amount ~ required "amount_cents" Cents.codec
  date <- _.date ~ required "date" Calendar.dayCodec
  note <- _.note ~ required "note" Codec.string
  in { from, to, amount, date, note }

transferInputCodec :: JsonCodec TransferInput
transferInputCodec = Codec.object "Transfer" transferProps

transfersCodec :: JsonCodec (Array Transfer)
transfersCodec = Codec.array $ Codec.object "Transfer" ado
  input <- transferOf ~ transferProps
  id <- _.id ~ required "id" Id.codec
  in Record.merge input { id }
