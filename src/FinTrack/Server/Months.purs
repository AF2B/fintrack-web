-- | What the services tell about a month: which ones exist, what changed since the last
-- | one and what is coming.
module FinTrack.Server.Months
  ( CategoryChange
  , Change
  , ChangeRow
  , Changes
  , ForecastMonth
  , Months
  , StatementDue
  , Upcoming
  , UpcomingExpense
  , changes
  , changesCodec
  , close
  , filePath
  , forecast
  , forecastCodec
  , forecastMonthCodec
  , months
  , monthsCodec
  , reopen
  , reportPath
  , upcoming
  , upcomingCodec
  ) where

import Prelude

import Data.Codec ((~))
import Data.Codec.Argonaut (JPropCodec, JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Maybe (Maybe)
import FinTrack.Server.Codec (optional, orElse, required)
import FinTrack.Server.Entries (Summary)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import FinTrack.Value.Calendar (Day, Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (AccountId, CategoryId)
import FinTrack.Value.Id as Id
import Record as Record

-- | The month of today, and every month that a person can open.
type Months = { current :: Month, months :: Array Month }

type ChangeRow rest = (total :: Cents, previous :: Cents, difference :: Cents | rest)

-- | An amount beside the one of the month before.
type Change = Record (ChangeRow ())

-- | What changed in a category.
type CategoryChange = Record (ChangeRow (category :: CategoryId))

-- | What changed since the month before. When the month is not over, both count only
-- | until the same day.
type Changes =
  { previousMonth :: Month
  , until :: Maybe Day
  , expense :: Change
  , categories :: Array CategoryChange
  }

-- | A month that is coming, and how much there will be at its end.
type ForecastMonth = { month :: Month, summary :: Summary, accumulated :: Cents }

-- | An expense that is about to happen.
type UpcomingExpense =
  { description :: String
  , date :: Day
  , amount :: Cents
  , account :: Maybe AccountId
  , recorded :: Boolean -- ^ whether it is in the sheet already
  }

-- | A statement of a card that has to be paid.
type StatementDue =
  { account :: AccountId
  , name :: String
  , dueOn :: Day
  , remaining :: Cents
  , overdue :: Boolean
  }

-- | What has to be paid in the next days.
type Upcoming =
  { days :: Int, expenses :: Array UpcomingExpense, statements :: Array StatementDue }

months :: Request Months
months = Http.get "/months" monthsCodec

changes :: Month -> Request Changes
changes month = Http.get (monthPath month <> "/changes") changesCodec

forecast :: Request (Array ForecastMonth)
forecast = Http.get "/months/forecast" forecastCodec

upcoming :: Request Upcoming
upcoming = Http.get "/transactions/upcoming" upcomingCodec

-- | Freezes the entries of a month.
close :: Month -> Request Unit
close month = Http.send Post (monthPath month <> "/close") Http.noBody

-- | Lets the entries of a month change again.
reopen :: Month -> Request Unit
reopen month = Http.send Post (monthPath month <> "/reopen") Http.noBody

-- | Where the spreadsheet of a month is.
filePath :: Month -> String
filePath month = monthPath month <> "/export"

-- | Where the report of a month is.
reportPath :: Month -> String
reportPath month = "/reports/months/" <> Calendar.monthText month

monthPath :: Month -> String
monthPath month = "/months/" <> Calendar.monthText month

monthsCodec :: JsonCodec Months
monthsCodec = Codec.object "Months" ado
  current <- _.current ~ required "current" Calendar.monthCodec
  every <- _.months ~ required "months" (Codec.array Calendar.monthCodec)
  in { current, months: every }

changeOf :: forall rest. Record (ChangeRow rest) -> Change
changeOf { total, previous, difference } = { total, previous, difference }

changeProps :: JPropCodec Change
changeProps = ado
  total <- _.total ~ required "total_cents" Cents.codec
  previous <- _.previous ~ required "previous_cents" Cents.codec
  difference <- _.difference ~ required "difference_cents" Cents.codec
  in { total, previous, difference }

changesCodec :: JsonCodec Changes
changesCodec = Codec.object "Changes" ado
  previousMonth <- _.previousMonth ~ required "previous_month" Calendar.monthCodec
  until <- _.until ~ optional "until" Calendar.dayCodec
  expense <- _.expense ~ required "expense" (Codec.object "Change" changeProps)
  categories <- _.categories ~ required "categories" (Codec.array categoryChange)
  in { previousMonth, until, expense, categories }
  where
  categoryChange = Codec.object "Change" ado
    change <- changeOf ~ changeProps
    category <- _.category ~ required "category" Id.codec
    in Record.merge change { category }

forecastMonthCodec :: JsonCodec ForecastMonth
forecastMonthCodec = Codec.object "Month" ado
  month <- _.month ~ required "month" Calendar.monthCodec
  summary <- _.summary ~ required "summary" Entries.summaryCodec
  accumulated <- _.accumulated ~ required "accumulated_cents" Cents.codec
  in { month, summary, accumulated }

forecastCodec :: JsonCodec (Array ForecastMonth)
forecastCodec = Codec.object "Forecast" (required "months" (Codec.array forecastMonthCodec))

upcomingCodec :: JsonCodec Upcoming
upcomingCodec = Codec.object "Upcoming" ado
  days <- _.days ~ required "days" Codec.int
  expenses <- _.expenses ~ required "expenses" (Codec.array expenseCodec)
  statements <- _.statements ~ orElse [] (optional "statements" (Codec.array statementCodec))
  in { days, expenses, statements }

expenseCodec :: JsonCodec UpcomingExpense
expenseCodec = Codec.object "Expense" ado
  description <- _.description ~ required "description" Codec.string
  date <- _.date ~ required "date" Calendar.dayCodec
  amount <- _.amount ~ required "amount_cents" Cents.codec
  account <- _.account ~ optional "account" Id.codec
  recorded <- _.recorded ~ required "recorded" Codec.boolean
  in { description, date, amount, account, recorded }

statementCodec :: JsonCodec StatementDue
statementCodec = Codec.object "Statement" ado
  account <- _.account ~ required "account" Id.codec
  name <- _.name ~ required "name" Codec.string
  dueOn <- _.dueOn ~ required "due_on" Calendar.dayCodec
  remaining <- _.remaining ~ required "remaining_cents" Cents.codec
  overdue <- _.overdue ~ orElse false (optional "overdue" Codec.boolean)
  in { account, name, dueOn, remaining, overdue }
