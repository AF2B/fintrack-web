-- | The entries of a month: what they are filtered by, and a line for each one.
module FinTrack.Page.Home.Entries
  ( Actions
  , Dates
  , filterBar
  , noDates
  , table
  , tagBar
  , wholeDay
  ) where

import Prelude

import Control.Alternative (guard)
import Data.Array as Array
import Data.Maybe (Maybe(..), maybe)
import Data.Set (Set)
import Data.Set as Set
import FinTrack.Page.Home.Order (Order)
import FinTrack.Page.Home.Order as Order
import FinTrack.Page.Home.Receipt as Receipt
import FinTrack.Server.Accounts (Account)
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Entries (AccountFilter(..), Direction, Filter, Installment, TagTotal, Transaction)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Remote (Remote)
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Field (Choice)
import FinTrack.Ui.Html (css, maybeHtml, whenHtml)
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Table as Table
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (EntryId)
import FinTrack.Value.Id as Id
import FinTrack.Words.Accounts as Accounts
import FinTrack.Words.Coupons as Coupons
import FinTrack.Words.Entries as Words
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Forms as Forms
import FinTrack.Words.Receipts as Receipts
import Halogen.HTML as HH
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Halogen.HTML.Properties.ARIA as ARIA

-- | The dates of the filter as the browser reports them, also while a person types one.
type Dates = { from :: String, to :: String }

noDates :: Dates
noDates = { from: "", to: "" }

-- | While a person types 2026, the browser reports the years 2, 20 and 202.
wholeDay :: String -> Maybe Day
wholeDay written = do
  day <- Calendar.readDay written
  guard (written >= firstDay)
  pure day
  where
  firstDay = "1900-01-01"

filterBar
  :: forall widget action
   . { filter :: Filter
     , dates :: Dates
     , order :: Order
     , categories :: Array Category
     , accounts :: Array Account
     , change :: Filter -> action
     , typeDates :: Dates -> action
     , chooseOrder :: Order -> action
     , clear :: action
     , searchEveryMonth :: action
     }
  -> HH.HTML widget action
filterBar bar@{ filter, dates, order, categories, accounts, change } =
  HH.element (HH.ElemName "search") [ css "filter", ARIA.label Words.filter ]
    ( [ labelled Words.search $ HH.input
          [ HP.type_ HP.InputSearch
          , HP.placeholder Words.searchHint
          , HP.value filter.search
          , HE.onValueInput \search -> change filter { search = search }
          ]
      , labelled (Fields.label Category) $ choice (maybe "" Id.toText filter.category)
          (\code -> change filter { category = Id.fromText <$> nonEmpty code })
          ([ { value: "", label: Words.all } ] <> map categoryOption categories)
      , whenHtml (not (Array.null accounts)) \_ -> labelled (Fields.label Account) $ choice
          (Entries.accountFilterCode filter.account)
          (\code -> change filter { account = accountFilterOf code })
          (accountOptions accounts)
      , labelled (Fields.label Direction) $ choice (maybe "" Entries.directionCode filter.direction)
          (\code -> change filter { direction = Entries.directionOf code })
          ([ { value: "", label: Words.allDirections } ] <> map directionOption Entries.directions)
      , labelled Words.from $ date dates.from \written -> bar.typeDates dates { from = written }
      , labelled Words.to $ date dates.to \written -> bar.typeDates dates { to = written }
      , labelled Words.order $ choice (Order.code order)
          (\code -> bar.chooseOrder (maybe order identity (Order.ofCode code)))
          (map orderOption Order.every)
      ] <> if Entries.isFiltering filter || dates /= noDates then uses else []
    )
  where
  uses =
    [ Button.view (Button.secondary Words.clearFilter bar.clear)
    , Button.view (Button.secondary Words.everyMonth bar.searchEveryMonth)
    ]
  categoryOption category =
    { value: Id.toText category.id
    , label: Names.option category (Names.category categories category.id)
    }
  orderOption known = { value: Order.code known, label: Order.label known }

labelled :: forall widget action. String -> HH.HTML widget action -> HH.HTML widget action
labelled label control = HH.label_ [ HH.text label, control ]

choice
  :: forall widget action
   . String
  -> (String -> action)
  -> Array Choice
  -> HH.HTML widget action
choice chosen choose options = HH.select [ HE.onValueChange choose ] (map option options)
  where
  option { value, label } = HH.option [ HP.value value, HP.selected (value == chosen) ] [ HH.text label ]

date :: forall widget action. String -> (String -> action) -> HH.HTML widget action
date written write =
  HH.input [ HP.type_ HP.InputDate, HP.value written, HE.onValueInput write ]

accountOptions :: Array Account -> Array Choice
accountOptions accounts =
  [ { value: "", label: Accounts.all }
  , { value: Entries.accountFilterCode WithoutAccount, label: Accounts.none }
  ] <> map option accounts
  where
  option account = { value: Id.toText account.id, label: Names.option account account.name }

accountFilterOf :: String -> AccountFilter
accountFilterOf code
  | code == "" = AnyAccount
  | code == Entries.accountFilterCode WithoutAccount = WithoutAccount
  | otherwise = OfAccount (Id.fromText code)

directionOption :: Direction -> Choice
directionOption direction =
  { value: Entries.directionCode direction, label: Names.direction direction }

nonEmpty :: String -> Maybe String
nonEmpty written = if written == "" then Nothing else Just written

-- | The tags of the month, each one with what it adds up to. Choosing one lists only its
-- | entries, and choosing it again lists all.
tagBar
  :: forall widget action
   . (String -> action)
  -> String -- ^ the chosen tag, or an empty text
  -> Array TagTotal
  -> HH.HTML widget action
tagBar choose chosen tags = whenHtml (not (Array.null tags)) \_ ->
  HH.ul [ css "tags", ARIA.label Words.tags ] (map item tags)
  where
  item total@{ tag } = HH.li_
    [ HH.button
        [ HP.type_ HP.ButtonButton
        , css "tag"
        , ARIA.pressed (show (tag == chosen))
        , HE.onClick \_ -> choose (if tag == chosen then "" else tag)
        ]
        [ HH.span_ [ HH.text ("#" <> tag) ]
        , HH.span [ css "tag-total" ] [ HH.text (describe total) ]
        ]
    ]
  describe { count, income, expense } = Words.tagCount count
    <> part Entries.Expense expense
    <> part Entries.Income income
  part direction amount
    | Cents.isPositive amount = " · " <> Names.amount { direction, amount }
    | otherwise = ""

-- | What a person can do with a line.
type Actions action =
  { mark :: Set EntryId -> action -- ^ marks exactly these entries
  , edit :: Transaction -> action
  , prove :: Transaction -> action -- ^ attaches a receipt
  , viewItems :: Transaction -> action -- ^ shows the coupon
  , delete :: Transaction -> action
  }

-- | The entries, one per line. The ones of a closed month can only be read.
table
  :: forall widget action
   . Actions action
  -> { categories :: Array Category
     , accounts :: Remote (Array Account)
     , closed :: Boolean
     , marked :: Set EntryId
     }
  -> Array Transaction
  -> HH.HTML widget action
table on { categories, accounts, closed, marked } entries = Table.view look columns entries
  where
  look = (Table.plain (Id.toText <<< _.id)) { table = [ "table", "entries" ] }
  columns = if closed then readOnly else [ checks ] <> readOnly <> [ uses ]
  readOnly =
    [ Table.custom "table-date entry-day" (Fields.label Date) \entry ->
        [ HH.text (Calendar.formatDay entry.date) ]
    , Table.custom "table-words entry-what" (Fields.label Description) (description on.viewItems)
    , Table.custom "entry-category" (Fields.label Category) \{ category, account } ->
        [ HH.text (Names.category categories category), Names.accountDetail accounts account ]
    , ( Table.custom "table-muted entry-direction" (Fields.label Direction) \{ direction } ->
          [ HH.text (Names.direction direction) ]
      ) { isTitleAligned = true }
    , ( Table.custom "table-number entry-amount" (Fields.label Amount) \entry ->
          [ HH.text (Names.amount entry) ]
      ) { isTitleAligned = true }
    ]
  checks = Table.controlled "entry-check" [ checkAll on.mark marked entries ] \entry ->
    [ checkOne on.mark marked entry ]
  uses = (Table.custom "table-actions entry-actions" Words.actions (actionsOf on)) { isTitleAligned = true }

checkAll
  :: forall widget action
   . (Set EntryId -> action)
  -> Set EntryId
  -> Array Transaction
  -> HH.HTML widget action
checkAll mark marked entries = checkbox Words.markAll isAllMarked \_ ->
  mark (if isAllMarked then Set.empty else Set.fromFoldable (map _.id entries))
  where
  isAllMarked = Array.all (\{ id } -> Set.member id marked) entries

checkOne
  :: forall widget action
   . (Set EntryId -> action)
  -> Set EntryId
  -> Transaction
  -> HH.HTML widget action
checkOne mark marked { id, description: name, date: day } =
  checkbox (Words.mark name (Calendar.formatDay day)) (Set.member id marked) \isMarked ->
    mark (if isMarked then Set.insert id marked else Set.delete id marked)

checkbox :: forall widget action. String -> Boolean -> (Boolean -> action) -> HH.HTML widget action
checkbox label isChecked change = HH.input
  [ HP.type_ HP.InputCheckbox
  , css "table-check"
  , ARIA.label label
  , HP.checked isChecked
  , HE.onChecked change
  ]

actionsOf :: forall widget action. Actions action -> Transaction -> Array (HH.HTML widget action)
actionsOf on entry =
  [ Button.view (Button.quietAbout subject Forms.edit (on.edit entry))
  , Button.view
      ((Button.quiet Receipts.title (on.prove entry)) { accessible = Receipts.titleOf subject })
  , Button.view (Button.quietAbout subject Forms.delete (on.delete entry))
  ]
  where
  subject = Names.entry entry

description
  :: forall widget action
   . (Transaction -> action)
  -> Transaction
  -> Array (HH.HTML widget action)
description viewItems entry =
  [ HH.text entry.description
  , maybeHtml entry.installment installment
  , whenHtml (entry.note /= "") \_ -> note [ HH.text entry.note ]
  , whenHtml entry.hasReceipt \_ -> note [ Receipt.link entry ]
  , whenHtml entry.hasCoupon \_ -> note
      [ Button.view
          ( (Button.quiet Coupons.view (viewItems entry))
              { accessible = Coupons.viewOf (Names.entry entry) }
          )
      ]
  ]
  where
  note = HH.span [ css "entry-note" ]

installment :: forall widget action. Installment -> HH.HTML widget action
installment { number, count } =
  HH.span [ css "entry-installment" ] [ HH.text (Words.installment number count) ]
