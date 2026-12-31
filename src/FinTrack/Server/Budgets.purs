-- | Limits of what a person means to spend in each category of a month.
module FinTrack.Server.Budgets
  ( Budget
  , BudgetCategory
  , Budgets
  , BudgetsSummary
  , Status(..)
  , Usual
  , UsualSpending
  , budgets
  , budgetsCodec
  , copy
  , set
  , usual
  , usualCodec
  ) where

import Prelude

import Data.Codec ((~))
import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import FinTrack.Server.Codec (enumeration, required)
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import FinTrack.Value.Calendar (Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (CategoryId)
import FinTrack.Value.Id as Id
import FinTrack.Value.Share (Share)
import FinTrack.Value.Share as Share

-- | How close the spending is to the limit.
data Status = Unlimited | Within | Close | Over

derive instance Eq Status

type BudgetCategory = { id :: CategoryId, label :: String, icon :: String }

type Budget =
  { category :: BudgetCategory
  , limit :: Cents
  , spent :: Cents
  , remaining :: Cents
  , used :: Share
  , status :: Status
  }

type BudgetsSummary =
  { limit :: Cents
  , spent :: Cents
  , remaining :: Cents
  , unplanned :: Cents -- ^ what was spent in categories without a limit
  }

type Budgets = { budgets :: Array Budget, summary :: BudgetsSummary }

type UsualSpending = { category :: CategoryId, average :: Cents }

-- | What a person usually spends, from the last months that had expenses.
type Usual = { months :: Int, categories :: Array UsualSpending }

budgets :: Month -> Request Budgets
budgets month = Http.get (budgetsPath month) budgetsCodec

usual :: Month -> Request Usual
usual month = Http.get (budgetsPath month <> "/usual") usualCodec

-- | Changes the limit of a category. Zero takes the limit away.
set :: Month -> CategoryId -> Cents -> Request Unit
set month category = Http.send Put path <<< Http.jsonBody <<< Codec.encode limitCodec
  where
  path = budgetsPath month <> "/" <> Id.toText category
  limitCodec = Codec.object "Limit" (required "limit_cents" Cents.codec)

-- | Repeats the limits of the month before.
copy :: Month -> Request Unit
copy month = Http.send Post (budgetsPath month <> "/copy") Http.noBody

budgetsPath :: Month -> String
budgetsPath month = "/budgets/" <> Calendar.monthText month

budgetsCodec :: JsonCodec Budgets
budgetsCodec = Codec.object "Budgets" ado
  every <- _.budgets ~ required "budgets" (Codec.array budgetCodec)
  summary <- _.summary ~ required "summary" summaryCodec
  in { budgets: every, summary }

summaryCodec :: JsonCodec BudgetsSummary
summaryCodec = Codec.object "Summary" ado
  limit <- _.limit ~ required "limit_cents" Cents.codec
  spent <- _.spent ~ required "spent_cents" Cents.codec
  remaining <- _.remaining ~ required "remaining_cents" Cents.codec
  unplanned <- _.unplanned ~ required "unplanned_cents" Cents.codec
  in { limit, spent, remaining, unplanned }

budgetCodec :: JsonCodec Budget
budgetCodec = Codec.object "Budget" ado
  category <- _.category ~ required "category" categoryCodec
  limit <- _.limit ~ required "limit_cents" Cents.codec
  spent <- _.spent ~ required "spent_cents" Cents.codec
  remaining <- _.remaining ~ required "remaining_cents" Cents.codec
  used <- _.used ~ required "used_bp" Share.codec
  status <- _.status ~ required "status" statusCodec
  in { category, limit, spent, remaining, used, status }

categoryCodec :: JsonCodec BudgetCategory
categoryCodec = Codec.object "Category" ado
  id <- _.id ~ required "id" Id.codec
  label <- _.label ~ required "label" Codec.string
  icon <- _.icon ~ required "icon" Codec.string
  in { id, label, icon }

statusCodec :: JsonCodec Status
statusCodec = enumeration "Status" [ Unlimited, Within, Close, Over ] case _ of
  Unlimited -> "none"
  Within -> "ok"
  Close -> "warning"
  Over -> "over"

usualCodec :: JsonCodec Usual
usualCodec = Codec.object "Usual" ado
  months <- _.months ~ required "months" Codec.int
  categories <- _.categories ~ required "categories" (Codec.array spendingCodec)
  in { months, categories }
  where
  spendingCodec = Codec.object "Spending" ado
    category <- _.category ~ required "category" Id.codec
    average <- _.average ~ required "average_cents" Cents.codec
    in { category, average }
