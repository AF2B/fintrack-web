-- | One number: what a person can spend today. Touching it opens the whole account.
module FinTrack.Page.Home.Allowance
  ( panel
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), maybe)
import Data.Tuple (Tuple(..), fst, snd)
import FinTrack.Server.Allowance (Allowance, Cause(..), Income, Movement)
import FinTrack.Server.Entries (Direction(..))
import FinTrack.Server.Remote (Remote)
import FinTrack.Server.Remote as Remote
import FinTrack.Ui.Html (css, detail, whenHtml)
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Table as Table
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Words.Allowance as Words
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Forecast as Forecast
import Halogen.HTML as HH

-- | Silent for who has no money recorded yet.
panel
  :: forall widget action
   . action -- ^ tries again
  -> Remote Allowance
  -> HH.HTML widget action
panel retry remote = whenHtml isWorthy \_ ->
  Page.panel { title: Words.title, actions: [] } [ Page.loaded retry remote content ]
  where
  isWorthy = maybe true hasAny (Remote.loaded remote)
  hasAny { cash, movements } = cash /= Cents.zero || not (Array.null movements)

content :: forall widget action. Allowance -> Array (HH.HTML widget action)
content known =
  [ HH.details [ css "allowance" ]
      [ HH.summary [ css "allowance-number" ]
          [ HH.span [ css "allowance-amount" ] [ HH.text (Cents.format known.amount) ]
          , HH.span [ css "allowance-open" ] [ HH.text Words.account ]
          ]
      , accountTable known
      , HH.p [ css "allowance-note" ] [ HH.text (Words.tightest (Calendar.formatDay known.tightest)) ]
      ]
  , whenHtml (Cents.isPositive known.missing) \_ -> HH.p [ css "allowance-missing" ]
      [ HH.text (Words.missing (Cents.format known.missing) (Calendar.formatDay known.tightest)) ]
  , HH.p [ css "allowance-note" ] [ HH.text (horizon known) ]
  ] <> map lateNote known.late

horizon :: Allowance -> String
horizon { until, income } = case income of
  Just { description, amount } ->
    Words.untilIncome (Calendar.formatDay until) description (Cents.format amount)
  Nothing -> Words.untilDay (Calendar.formatDay until)

lateNote :: forall widget action. Income -> HH.HTML widget action
lateNote { description, date } =
  HH.p [ css "allowance-note" ] [ HH.text (Words.late description (Calendar.formatDay date)) ]

-- | A line of the account. What the person has and what is put aside have no day.
type Line = { date :: Maybe Day, description :: String, isPending :: Boolean, amount :: String }

linesOf :: Allowance -> Array Line
linesOf { cash, reserved, movements } =
  [ { date: Nothing, description: Words.cash, isPending: false, amount: Cents.format cash } ]
    <> putAside
    <> map ofMovement movements
  where
  putAside
    | reserved == Cents.zero = []
    | otherwise =
        [ { date: Nothing
          , description: Words.reserved
          , isPending: false
          , amount: signed (Cents.negated reserved)
          }
        ]

ofMovement :: Movement -> Line
ofMovement { date, description, cause, change, recorded } =
  { date: Just date, description: nameOf cause description, isPending: not recorded, amount: signed change }

nameOf :: Cause -> String -> String
nameOf cause description = case cause of
  Planned -> description
  StatementDue -> Forecast.statementOf description
  CardTransfer -> Words.cardPayment description

signed :: Cents -> String
signed change = Names.amount { direction, amount: Cents.absolute change }
  where
  direction = if Cents.isPositive change then Income else Expense

accountTable :: forall widget action. Allowance -> HH.HTML widget action
accountTable = Table.scrolling (show <<< fst) columns <<< Array.mapWithIndex Tuple <<< linesOf
  where
  -- Two lines can be equal: only the place tells them apart.
  columns =
    [ Table.date (Fields.label Date) \line -> [ HH.text (maybe "" Calendar.formatDay (snd line).date) ]
    , Table.words (Fields.label Description) \line ->
        [ HH.text (snd line).description
        , whenHtml (snd line).isPending \_ -> detail [ HH.text Forecast.notRecorded ]
        ]
    , Table.number (Fields.label Amount) \line -> [ HH.text (snd line).amount ]
    ]
