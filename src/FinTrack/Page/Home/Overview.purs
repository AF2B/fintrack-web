-- | The numbers of a month, and what in it deserves attention.
module FinTrack.Page.Home.Overview
  ( changes
  , pressure
  , spending
  , summaryFigures
  , upcoming
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe, maybe)
import Data.Tuple (Tuple(..), fst, snd)
import FinTrack.Server.Accounts (Account)
import FinTrack.Server.Budgets (Budget, Budgets, Status(..))
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Entries (Direction(..), Spent, Summary)
import FinTrack.Server.Months (Changes, StatementDue, Upcoming, UpcomingExpense)
import FinTrack.Server.Remote (Remote)
import FinTrack.Server.Remote as Remote
import FinTrack.Ui.Figures as Figures
import FinTrack.Ui.Html (classes, css, detail, whenHtml)
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Table as Table
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (AccountId, CategoryId)
import FinTrack.Value.Share as Share
import FinTrack.Words.Budgets as Budgets
import FinTrack.Words.Changes as Changes
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Forecast as Forecast
import FinTrack.Words.Home as Words
import Halogen.HTML as HH

summaryFigures :: forall widget action. Summary -> HH.HTML widget action
summaryFigures { balance, income, expense, spendingRate } = Figures.figures Words.summary
  [ { label: Words.balance, value: Cents.format balance }
  , { label: Words.income, value: Cents.format income }
  , { label: Words.expense, value: Cents.format expense }
  , { label: Words.spendingRate
    , value: if income == Cents.zero then Words.noIncome else Share.format spendingRate
    }
  ]

-- | The categories that took the most money.
spending
  :: forall widget action
   . (CategoryId -> action) -- ^ shows the entries of a category
  -> Array Category
  -> Array Spent
  -> HH.HTML widget action
spending choose categories spent = Page.panel { title: Words.spending, actions: [] }
  [ if Array.null spent then Page.empty Words.noSpending
    else Figures.choosableBars choose
      (Figures.spendingBars categories (Array.take highlightedCategories spent))
  ]

highlightedCategories :: Int
highlightedCategories = 3

-- | The budgets that are almost gone, or already passed. Silent when there is none.
pressure
  :: forall widget action
   . { retry :: action, choose :: CategoryId -> action }
  -> Remote Budgets
  -> HH.HTML widget action
pressure { retry, choose } budgets = whenHtml isWorthy \_ ->
  Page.panel { title: Budgets.pressure, actions: [] }
    [ Page.loaded retry budgets \known ->
        [ Figures.choosableBars choose (map Figures.budgetBar (tight known)) ]
    ]
  where
  isWorthy = maybe true (not <<< Array.null <<< tight) (Remote.loaded budgets)
  tight = Array.filter isUnderPressure <<< _.budgets

isUnderPressure :: Budget -> Boolean
isUnderPressure { status } = case status of
  Unlimited -> false
  Within -> false
  Close -> true
  Over -> true

-- | What is different from the month before. Silent when there is nothing to compare.
changes
  :: forall widget action
   . action -- ^ tries again
  -> Array Category
  -> Remote Changes
  -> HH.HTML widget action
changes retry categories remote = whenHtml isComparable \_ ->
  Page.panel { title: Changes.title, actions: [] }
    [ Page.loaded retry remote \known ->
        [ HH.p_ [ HH.text (summarize known) ]
        , whenHtml (not (Array.null known.categories)) \_ -> changeTable categories known
        ]
    ]
  where
  isComparable = maybe true hasBoth (Remote.loaded remote)
  hasBoth { expense } = Cents.isPositive expense.total && Cents.isPositive expense.previous

summarize :: Changes -> String
summarize { expense, previousMonth, until } = sentence <> maybe "" untilDay until
  where
  month = Calendar.formatMonth previousMonth
  amount = Cents.format (Cents.absolute expense.difference)
  untilDay day = " " <> Changes.until (Calendar.dayOfMonth day)
  sentence = case compare expense.difference Cents.zero of
    GT -> Changes.more amount month
    EQ -> Changes.same month
    LT -> Changes.less amount month

changeTable :: forall widget action. Array Category -> Changes -> HH.HTML widget action
changeTable categories = Table.stacked _.name columns <<< map named <<< Array.take highlightedChanges <<< _.categories
  where
  named change = { name: Names.category categories change.category, change }
  columns =
    [ Table.text (Fields.label Category) \{ name } -> [ HH.text name ]
    , Table.number Changes.previousMonth \{ change } -> [ HH.text (Cents.format change.previous) ]
    , Table.number Changes.thisMonth \{ change } -> [ HH.text (Cents.format change.total) ]
    , Table.number Changes.difference \{ change } -> [ HH.text (formatDifference change.difference) ]
    ]

highlightedChanges :: Int
highlightedChanges = 5

formatDifference :: Cents -> String
formatDifference difference = Names.amount { direction, amount: Cents.absolute difference }
  where
  direction = if Cents.isPositive difference then Income else Expense

-- | What has to be paid in the next days. Silent when there is nothing.
upcoming
  :: forall widget action
   . { retry :: action, accountsLink :: String -> HH.HTML widget action }
  -> Remote (Array Account)
  -> Remote Upcoming
  -> HH.HTML widget action
upcoming { retry, accountsLink } accounts remote = whenHtml isWorthy \_ ->
  Page.panel { title: Forecast.upcoming, actions: [] }
    [ Page.loaded retry remote \known ->
        [ HH.p [ css "explanation" ] [ HH.text (Forecast.upcomingExplanation known.days) ]
        , paymentTable accountsLink accounts (paymentsOf known)
        ]
    ]
  where
  isWorthy = maybe true (not <<< Array.null <<< paymentsOf) (Remote.loaded remote)

type Payment = { date :: Day, amount :: Cents, about :: Subject }

data Subject
  = Statement { card :: String, isOverdue :: Boolean }
  | Planned { description :: String, account :: Maybe AccountId, isRecorded :: Boolean }

paymentsOf :: Upcoming -> Array Payment
paymentsOf { expenses, statements } =
  Array.sortWith _.date (map ofStatement statements <> map ofExpense expenses)

ofStatement :: StatementDue -> Payment
ofStatement { name, dueOn, remaining, overdue } =
  { date: dueOn, amount: remaining, about: Statement { card: name, isOverdue: overdue } }

ofExpense :: UpcomingExpense -> Payment
ofExpense { description, date, amount, account, recorded } =
  { date, amount, about: Planned { description, account, isRecorded: recorded } }

paymentTable
  :: forall widget action
   . (String -> HH.HTML widget action)
  -> Remote (Array Account)
  -> Array Payment
  -> HH.HTML widget action
paymentTable accountsLink accounts = Table.scrolling (show <<< fst) columns <<< Array.mapWithIndex Tuple
  where
  -- Two payments can be equal: only the place tells them apart.
  columns =
    [ Table.date (Fields.label Date) \line -> [ HH.text (Calendar.formatDay (snd line).date) ]
    , Table.words (Fields.label Description) (subject <<< _.about <<< snd)
    , Table.number (Fields.label Amount) \line -> [ HH.text (Cents.format (snd line).amount) ]
    ]
  subject = case _ of
    Statement { card, isOverdue } ->
      [ accountsLink (Forecast.statementOf card)
      , whenHtml isOverdue \_ ->
          HH.span [ classes [ "table-detail", "overdue" ] ] [ HH.text Forecast.overdue ]
      ]
    Planned { description, account, isRecorded } ->
      [ HH.text description
      , Names.accountDetail accounts account
      , whenHtml (not isRecorded) \_ -> detail [ HH.text Forecast.notRecorded ]
      ]
