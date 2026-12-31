-- | Numbers in sight: a row of the important ones, and horizontal bars.
module FinTrack.Ui.Figures
  ( Bar
  , Figure
  , bars
  , budgetBar
  , choosableBars
  , figures
  , spendingBars
  ) where

import Prelude

import FinTrack.Server.Budgets (Budget, Status(..))
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Entries (Spent)
import FinTrack.Ui.Html (css, style)
import FinTrack.Ui.Names as Names
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (CategoryId)
import FinTrack.Value.Share (Share)
import FinTrack.Value.Share as Share
import FinTrack.Words.Budgets as Budgets
import Halogen.HTML as HH
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Halogen.HTML.Properties.ARIA as ARIA

type Figure = { label :: String, value :: String }

-- | A row of numbers. The first one is the one that matters the most.
figures :: forall widget action. String -> Array Figure -> HH.HTML widget action
figures label = HH.dl [ css "figures", ARIA.label label ] <<< map figure
  where
  figure { label: name, value } = HH.div [ css "figure" ]
    [ HH.dt_ [ HH.text name ], HH.dd_ [ HH.text value ] ]

-- | A share of a whole. The text says everything, so the bar itself is decoration.
type Bar key = { key :: key, label :: String, value :: String, share :: Share, isOver :: Boolean }

bars :: forall key widget action. Array (Bar key) -> HH.HTML widget action
bars = draw \bar -> HH.span_ [ HH.text bar.label ]

-- | Bars that open what is behind them.
choosableBars :: forall key widget action. (key -> action) -> Array (Bar key) -> HH.HTML widget action
choosableBars choose = draw \bar -> HH.button
  [ css "bars-choice", HP.type_ HP.ButtonButton, HE.onClick \_ -> choose bar.key ]
  [ HH.text bar.label ]

draw
  :: forall key widget action
   . (Bar key -> HH.HTML widget action)
  -> Array (Bar key)
  -> HH.HTML widget action
draw label = HH.ul [ css "bars" ] <<< map \bar -> HH.li_
  [ label bar
  , HH.span [ css "bars-value" ] [ HH.text bar.value ]
  , HH.span [ css "bars-track", ARIA.hidden "true" ]
      [ HH.span
          [ css (if bar.isOver then "bars-over" else "bars-bar")
          , style ("inline-size: " <> show (Share.toPercent bar.share) <> "%")
          ]
          []
      ]
  ]

budgetBar :: Budget -> Bar CategoryId
budgetBar { category, limit, spent, used, status } =
  { key: category.id
  , label: category.icon <> " " <> category.label <> " · " <> Names.budgetStatus status
  , value: Budgets.usage (Cents.format spent) (Cents.format limit) (Share.format used)
  , share: used
  , isOver: status == Over
  }

spendingBars :: Array Category -> Array Spent -> Array (Bar CategoryId)
spendingBars categories = map \{ category, total, share } ->
  { key: category
  , label: Names.category categories category
  , value: Cents.format total <> " · " <> Share.format share
  , share
  , isOver: false
  }
