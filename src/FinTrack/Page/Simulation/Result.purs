-- | What the decisions change in the months ahead.
module FinTrack.Page.Simulation.Result
  ( cardsPanel
  , comparison
  , goalsNote
  , line
  ) where

import Prelude

import Data.Array as Array
import Data.Int as Int
import Data.Maybe (Maybe(..), maybe)
import FinTrack.Server.Goals (Goals)
import FinTrack.Server.Simulation (CardOutlook, Outlook, Simulation)
import FinTrack.Ui.Html (css, whenHtml)
import FinTrack.Ui.LineChart (Line)
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Table as Table
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id as Id
import FinTrack.Words.Simulation as Words
import Halogen.HTML as HH

type Measure = { label :: String, read :: Outlook -> String }

measures :: Array Measure
measures =
  [ { label: Words.average, read: Cents.format <<< _.average }
  , { label: Words.lowest, read: Cents.format <<< _.lowest }
  , { label: Words.final, read: maybe "" (Cents.format <<< _.accumulated) <<< Array.last <<< _.months }
  , { label: Words.negative, read: maybe Words.never Calendar.formatMonth <<< _.negativeMonth }
  ]

-- | The numbers of now beside the ones after the decisions, if there is any.
comparison :: forall widget action. Boolean -> Simulation -> HH.HTML widget action
comparison isChanged { current, changed } = Table.stacked _.label columns measures
  where
  columns =
    [ Table.heading Words.measure \{ label } -> [ HH.text label ]
    , Table.number Words.current \{ read } -> [ HH.text (read current) ]
    ] <> if isChanged then [ Table.number Words.changed \{ read } -> [ HH.text (read changed) ] ] else []

-- | Whether what is left of a month pays for the goals.
goalsNote :: forall widget action. Cents -> Goals -> HH.HTML widget action
goalsNote average { summary: { monthly } } = whenHtml (monthly /= Cents.zero) \_ ->
  HH.p [ css "result-note" ]
    [ HH.text (Words.goals (Cents.format monthly) <> " ")
    , HH.strong_ [ HH.text (if average >= monthly then Words.goalsCovered else Words.goalsLate) ]
    ]

-- | How each month ends, over how it would end without the decisions.
line :: Boolean -> Simulation -> Line
line isChanged { current, changed } =
  { label: if isChanged then Words.changed else Words.balance
  , moment: Words.months
  , points: Array.mapWithIndex point changed.months
  , before: if isChanged then Just before else Nothing
  }
  where
  before = { label: Words.current, amounts: map _.accumulated current.months }
  point position { month, accumulated } =
    { position: Int.toNumber position
    , amount: accumulated
    , label: Calendar.formatShortMonth month
    }

-- | The statements that the decisions make larger.
cardsPanel :: forall widget action. Array CardOutlook -> HH.HTML widget action
cardsPanel cards = whenHtml (not (Array.null cards)) \_ ->
  Page.panel { title: Words.cards, actions: [] } [ Table.stacked keyOf columns cards ]
  where
  keyOf { account, dueOn } = Id.toText account <> " " <> Calendar.dayText dueOn
  columns =
    [ Table.heading Words.card \{ name } -> [ HH.text name ]
    , Table.text Words.dueOn \{ dueOn } -> [ HH.text (Calendar.formatDay dueOn) ]
    , Table.number Words.current \{ current } -> [ HH.text (Cents.format current) ]
    , Table.number Words.changed \{ changed } -> [ HH.text (Cents.format changed) ]
    ]
