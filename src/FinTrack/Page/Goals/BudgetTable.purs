-- | How much each category may take from a month, and how much it already took.
module FinTrack.Page.Goals.BudgetTable
  ( view
  ) where

import Prelude

import FinTrack.Server.Budgets (Budget, Budgets, BudgetsSummary, Status(..))
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Figures as Figures
import FinTrack.Ui.Html (css, whenHtml)
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Table as Table
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id as Id
import FinTrack.Value.Share as Share
import FinTrack.Words.Budgets as Words
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import Halogen.HTML as HH

view
  :: forall widget action
   . (Budget -> action) -- ^ changes a limit
  -> Budgets
  -> Array (HH.HTML widget action)
view change { budgets, summary } =
  [ whenHtml (Cents.isPositive summary.limit) \_ -> totals summary
  , Table.stacked (Id.toText <<< _.category.id) (columns change) budgets
  ]

totals :: forall widget action. BudgetsSummary -> HH.HTML widget action
totals { remaining, limit, spent, unplanned } = Figures.figures Words.totals
  [ { label: Words.available, value: Cents.format remaining }
  , { label: Words.totalLimit, value: Cents.format limit }
  , { label: Words.spent, value: Cents.format spent }
  , { label: Words.unplanned, value: Cents.format unplanned }
  ]

columns :: forall widget action. (Budget -> action) -> Array (Table.Column Budget (HH.HTML widget action))
columns change =
  [ Table.text (Fields.label Category) \{ category, status } ->
      [ HH.text (category.icon <> " " <> category.label)
      , HH.span [ css (statusClass status) ] [ HH.text (Names.budgetStatus status) ]
      ]
  , Table.number Words.limit \budget -> limited budget (Cents.format budget.limit)
  , Table.number Words.spent \{ spent } -> [ HH.text (Cents.format spent) ]
  , Table.number Words.available \budget -> limited budget (Cents.format budget.remaining)
  , Table.number Words.used \budget -> limited budget (Share.format budget.used)
  , Table.actions \budget ->
      [ Button.view (Button.quietAbout budget.category.label Words.set (change budget)) ]
  ]
  where
  limited { status } value = [ HH.text (if status == Unlimited then Words.noLimit else value) ]
  statusClass status = if status == Over then "budget-over" else "table-detail"
