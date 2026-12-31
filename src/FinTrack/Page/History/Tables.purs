-- | The tables that compare the months, the years and the files of the history.
module FinTrack.Page.History.Tables
  ( archives
  , months
  , spendingByMonth
  , years
  ) where

import Prelude

import Data.Array as Array
import Data.Map as Map
import Data.Maybe (maybe)
import Data.Tuple (Tuple(..))
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Entries (Summary)
import FinTrack.Server.History (Archive, History, MonthHistory, YearHistory)
import FinTrack.Ui.Html (detail)
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Table (Column)
import FinTrack.Ui.Table as Table
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id as Id
import FinTrack.Value.Share as Share
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.History as Words
import FinTrack.Words.Home as Home
import Halogen.HTML as HH

months :: forall widget action. Array MonthHistory -> HH.HTML widget action
months = Table.stacked (Calendar.monthText <<< _.month) $
  [ Table.text Words.month \{ month } -> [ HH.text (Calendar.formatMonth month) ] ]
    <> totals _.summary
    <> [ Table.number Home.spendingRate \{ summary } -> [ HH.text (spendingRate summary) ] ]

spendingRate :: Summary -> String
spendingRate { income, spendingRate: rate }
  | income == Cents.zero = Home.noIncome
  | otherwise = Share.format rate

years :: forall widget action. Array YearHistory -> HH.HTML widget action
years = Table.stacked (show <<< _.year) $
  [ Table.heading Words.year \{ year } -> [ HH.text (show year) ]
  , Table.number Words.monthCount \{ monthCount } -> [ HH.text (show monthCount) ]
  ]
    <> totals _.summary
    <>
      [ money Words.monthlyIncome _.monthlyIncome
      , money Words.monthlyExpense _.monthlyExpense
      ]

-- | The closed months and the imported files that the history has.
archives
  :: forall widget action
   . (Archive -> Array (HH.HTML widget action)) -- ^ what a person can do with one
  -> Array Archive
  -> HH.HTML widget action
archives actions = Table.stacked (Id.toText <<< _.id) $
  [ Table.words Words.period \{ name, month, origin } ->
      [ HH.text (maybe name Calendar.formatMonth month)
      , detail [ HH.text (Names.archiveOrigin origin) ]
      ]
  , Table.date Words.registeredOn \{ registeredOn } ->
      [ HH.text (Calendar.formatDay registeredOn) ]
  , Table.number Words.entries \{ count } -> [ HH.text (show count) ]
  ]
    <> totals _.summary
    <> [ Table.actions actions ]

-- | One line for each category, and one column for each month.
spendingByMonth :: forall widget action. Array Category -> History -> HH.HTML widget action
spendingByMonth categories { months: every, spending } =
  Table.scrolling (Id.toText <<< _.category) ([ category ] <> map ofMonth every) spending
  where
  category = Table.heading (Fields.label Category) \line ->
    [ HH.text (Names.category categories line.category) ]
  ofMonth { month, spending: spent } = Table.number (Calendar.formatShortMonth month) \line ->
    [ HH.text (maybe Home.noIncome Cents.format (Map.lookup line.category totalOf)) ]
    where
    totalOf = Map.fromFoldable (map (\known -> Tuple known.category known.total) spent)

totals
  :: forall line widget action
   . (line -> Summary)
  -> Array (Column line (HH.HTML widget action))
totals summaryOf =
  [ money Home.income (_.income <<< summaryOf)
  , money Home.expense (_.expense <<< summaryOf)
  , money Home.balance (_.balance <<< summaryOf)
  ]

money
  :: forall line widget action
   . String
  -> (line -> Cents)
  -> Column line (HH.HTML widget action)
money title amountOf = Table.number title (Array.singleton <<< HH.text <<< Cents.format <<< amountOf)
