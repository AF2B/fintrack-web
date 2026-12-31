-- | Months that are closed and files that were imported, side by side.
module FinTrack.Server.History
  ( Archive
  , History
  , MonthHistory
  , Origin(..)
  , YearHistory
  , clear
  , filePath
  , history
  , historyCodec
  , import_
  , remove
  , reportPath
  ) where

import Prelude

import Data.Codec ((~))
import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Maybe (Maybe)
import FinTrack.Server.Codec (enumeration, optional, required)
import FinTrack.Server.Entries (Spent, Summary)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import FinTrack.Value.Calendar (Day, Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (ArchiveId)
import FinTrack.Value.Id as Id
import Web.File.File (File)

-- | How a period got into the history.
data Origin = ClosedMonth | ImportedFile

derive instance Eq Origin

type Archive =
  { id :: ArchiveId
  , name :: String
  , origin :: Origin
  , month :: Maybe Month
  , registeredOn :: Day
  , summary :: Summary
  , count :: Int
  }

type MonthHistory =
  { month :: Month, summary :: Summary, spending :: Array Spent, accumulated :: Cents }

type YearHistory =
  { year :: Int
  , monthCount :: Int
  , summary :: Summary
  , monthlyIncome :: Cents
  , monthlyExpense :: Cents
  }

type History =
  { archives :: Array Archive
  , months :: Array MonthHistory
  , years :: Array YearHistory
  , summary :: Summary
  , spending :: Array Spent
  , count :: Int
  }

history :: Request History
history = Http.get "/archives" historyCodec

-- | Adds the entries of files to the history. The sheet stays as it is.
import_ :: Array File -> Request Unit
import_ = Http.send Post "/archives" <<< Http.filesBody

remove :: ArchiveId -> Request Unit
remove id = Http.send Delete ("/archives/" <> Id.toText id) Http.noBody

clear :: Request Unit
clear = Http.send Delete "/archives" Http.noBody

-- | Where the spreadsheet of the history is.
filePath :: String
filePath = "/archives/export"

-- | Where the report of the history is.
reportPath :: String
reportPath = "/reports/history"

historyCodec :: JsonCodec History
historyCodec = Codec.object "History" ado
  archives <- _.archives ~ required "archives" (Codec.array archiveCodec)
  months <- _.months ~ required "months" (Codec.array monthCodec)
  years <- _.years ~ required "years" (Codec.array yearCodec)
  summary <- _.summary ~ required "summary" Entries.summaryCodec
  spending <- _.spending ~ required "spending" (Codec.array Entries.spentCodec)
  count <- _.count ~ required "count" Codec.int
  in { archives, months, years, summary, spending, count }

archiveCodec :: JsonCodec Archive
archiveCodec = Codec.object "Archive" ado
  id <- _.id ~ required "id" Id.codec
  name <- _.name ~ required "name" Codec.string
  origin <- _.origin ~ required "origin" originCodec
  month <- _.month ~ optional "month" Calendar.monthCodec
  registeredOn <- _.registeredOn ~ required "registered_on" Calendar.dayCodec
  summary <- _.summary ~ required "summary" Entries.summaryCodec
  count <- _.count ~ required "count" Codec.int
  in { id, name, origin, month, registeredOn, summary, count }

originCodec :: JsonCodec Origin
originCodec = enumeration "Origin" [ ClosedMonth, ImportedFile ] case _ of
  ClosedMonth -> "fechamento"
  ImportedFile -> "importacao"

monthCodec :: JsonCodec MonthHistory
monthCodec = Codec.object "Month" ado
  month <- _.month ~ required "month" Calendar.monthCodec
  summary <- _.summary ~ required "summary" Entries.summaryCodec
  spending <- _.spending ~ required "spending" (Codec.array Entries.spentCodec)
  accumulated <- _.accumulated ~ required "accumulated_cents" Cents.codec
  in { month, summary, spending, accumulated }

yearCodec :: JsonCodec YearHistory
yearCodec = Codec.object "Year" ado
  year <- _.year ~ required "year" Codec.int
  monthCount <- _.monthCount ~ required "month_count" Codec.int
  summary <- _.summary ~ required "summary" Entries.summaryCodec
  monthlyIncome <- _.monthlyIncome ~ required "monthly_income_cents" Cents.codec
  monthlyExpense <- _.monthlyExpense ~ required "monthly_expense_cents" Cents.codec
  in { year, monthCount, summary, monthlyIncome, monthlyExpense }
