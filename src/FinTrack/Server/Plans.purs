-- | Purchases split over months.
module FinTrack.Server.Plans
  ( Plan
  , Plans
  , anticipate
  , create
  , plans
  , plansCodec
  , remove
  , settle
  ) where

import Prelude

import Data.Codec ((~))
import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Maybe (Maybe)
import Data.Tuple (Tuple(..))
import FinTrack.Server.Codec (optional, required)
import FinTrack.Server.Entries (Entry)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import FinTrack.Value.Calendar (Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (AccountId, CategoryId, PlanId, RequestKey)
import FinTrack.Value.Id as Id
import Record as Record

type Plan =
  { id :: PlanId
  , description :: String
  , category :: CategoryId
  , total :: Cents
  , count :: Int
  , paidCount :: Int
  , remainingCount :: Int
  , remaining :: Cents
  , nextMonth :: Month
  , nextAmount :: Cents
  , account :: Maybe AccountId
  }

type Plans =
  { plans :: Array Plan
  , committed :: Cents
  , committedSoon :: Cents
  , soonMonths :: Int
  }

plans :: Request Plans
plans = Http.get "/installment-plans" plansCodec

-- | Splits a purchase over some months, the first one on the day of the entry.
create :: RequestKey -> Int -> Entry -> Request Unit
create key installments entry = Http.send Post "/installment-plans"
  $ Http.once key
  $ Http.jsonBody
  $ Codec.encode purchaseCodec (Record.merge entry { installments })
  where
  purchaseCodec = Codec.object "Purchase" ado
    purchase <- Entries.entryOf ~ Entries.entryProps
    count <- _.installments ~ required "installments" Codec.int
    in Record.merge purchase { installments: count }

-- | Pays today everything that is left.
settle :: PlanId -> Request Unit
settle id = Http.send Post (planPath id <> "/settle") Http.noBody

-- | Pays today the next installment. The services refuse when the plan has another
-- | number of installments left than the one on the screen: trying again never pays a
-- | second one.
anticipate :: Plan -> Request Unit
anticipate { id, remainingCount } = Http.send Post path Http.noBody
  where
  path = Http.withQuery (planPath id <> "/anticipate") [ Tuple "remaining" (show remainingCount) ]

remove :: PlanId -> Request Unit
remove id = Http.send Delete (planPath id) Http.noBody

planPath :: PlanId -> String
planPath id = "/installment-plans/" <> Id.toText id

plansCodec :: JsonCodec Plans
plansCodec = Codec.object "Plans" ado
  every <- _.plans ~ required "plans" (Codec.array planCodec)
  committed <- _.committed ~ required "committed_cents" Cents.codec
  committedSoon <- _.committedSoon ~ required "committed_soon_cents" Cents.codec
  soonMonths <- _.soonMonths ~ required "soon_months" Codec.int
  in { plans: every, committed, committedSoon, soonMonths }

planCodec :: JsonCodec Plan
planCodec = Codec.object "Plan" ado
  id <- _.id ~ required "id" Id.codec
  description <- _.description ~ required "description" Codec.string
  category <- _.category ~ required "category" Id.codec
  total <- _.total ~ required "total_cents" Cents.codec
  count <- _.count ~ required "count" Codec.int
  paidCount <- _.paidCount ~ required "paid_count" Codec.int
  remainingCount <- _.remainingCount ~ required "remaining_count" Codec.int
  remaining <- _.remaining ~ required "remaining_cents" Cents.codec
  nextMonth <- _.nextMonth ~ required "next_month" Calendar.monthCodec
  nextAmount <- _.nextAmount ~ required "next_amount_cents" Cents.codec
  account <- _.account ~ optional "account" Id.codec
  in
    { id
    , description
    , category
    , total
    , count
    , paidCount
    , remainingCount
    , remaining
    , nextMonth
    , nextAmount
    , account
    }
