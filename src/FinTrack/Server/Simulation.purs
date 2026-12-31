-- | What would happen to the balance if a person decided something.
module FinTrack.Server.Simulation
  ( CardOutlook
  , Change(..)
  , Monthly
  , Outlook
  , Purchase
  , RecurringChange
  , Scenario
  , Settlement
  , Simulation
  , changeFields
  , everyMonth
  , purchase
  , recurringChange
  , settlement
  , simulate
  , simulationCodec
  ) where

import Prelude

import Data.Array as Array
import Data.Codec ((~))
import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Maybe (Maybe(..))
import FinTrack.Server.Codec (optional, required)
import FinTrack.Server.Entries (Direction)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import FinTrack.Server.Months (ForecastMonth)
import FinTrack.Server.Months as Months
import FinTrack.Value.Calendar (Day, Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (AccountId, PlanId, RecurringId)
import FinTrack.Value.Id as Id

type Purchase = { amount :: Cents, installments :: Int, date :: Day, account :: Maybe AccountId }

type Monthly = { direction :: Direction, amount :: Cents, from :: Month, until :: Maybe Month }

type RecurringChange = { id :: RecurringId, amount :: Cents, from :: Month }

type Settlement = { plan :: PlanId, amount :: Cents }

-- | A decision that a person is thinking about.
data Change
  = Buying Purchase -- ^ something new, at once or in installments
  | EveryMonth Monthly -- ^ money that would come in or go out every month
  | ChangingRecurring RecurringChange -- ^ another amount for what repeats; zero ends it
  | Settling Settlement -- ^ paying today what is left of a plan

derive instance Eq Change
derive instance Ord Change

-- | Decisions put together, over some months.
type Scenario =
  { months :: Int
  , living :: Maybe Cents -- ^ day-to-day spending of a month; nothing uses the average
  , changes :: Array Change
  }

type Outlook =
  { months :: Array ForecastMonth
  , average :: Cents
  , lowest :: Cents
  , negativeMonth :: Maybe Month -- ^ the first one that ends below zero
  }

-- | A statement of a card that the changes make larger.
type CardOutlook =
  { account :: AccountId, name :: String, dueOn :: Day, current :: Cents, changed :: Cents }

type Simulation =
  { living :: Cents, current :: Outlook, changed :: Outlook, cards :: Array CardOutlook }

simulate :: Scenario -> Request Simulation
simulate scenario =
  Http.ask Post "/months/simulation" (Http.jsonBody (Codec.encode scenarioCodec scenario)) simulationCodec

-- | The name that the services give to each change when they refuse it, such as
-- | `purchases[1]`.
changeFields :: Array Change -> Array String
changeFields changes = Array.mapWithIndex field changes
  where
  field index change = list <> "[" <> show (Array.length (Array.filter isSame before)) <> "]"
    where
    list = listName change
    before = Array.take index changes
    isSame other = listName other == list

listName :: Change -> String
listName = case _ of
  Buying _ -> "purchases"
  EveryMonth _ -> "monthly"
  ChangingRecurring _ -> "recurring"
  Settling _ -> "settlements"

-- | Describes a scenario as the services read it: one list for each kind of change. The
-- | order between kinds is lost, and it means nothing.
scenarioCodec :: JsonCodec Scenario
scenarioCodec = Codec.object "Scenario" ado
  months <- _.months ~ required "months" Codec.int
  living <- _.living ~ optional "living_cents" Cents.codec
  purchases <- Array.mapMaybe purchase <<< _.changes ~ required "purchases" (Codec.array purchaseCodec)
  monthly <- Array.mapMaybe everyMonth <<< _.changes ~ required "monthly" (Codec.array monthlyCodec)
  recurring <- Array.mapMaybe recurringChange <<< _.changes ~ required "recurring" (Codec.array recurringCodec)
  settlements <- Array.mapMaybe settlement <<< _.changes ~ required "settlements" (Codec.array settlementCodec)
  in
    { months
    , living
    , changes: map Buying purchases
        <> map EveryMonth monthly
        <> map ChangingRecurring recurring
        <> map Settling settlements
    }

purchase :: Change -> Maybe Purchase
purchase = case _ of
  Buying change -> Just change
  EveryMonth _ -> Nothing
  ChangingRecurring _ -> Nothing
  Settling _ -> Nothing

everyMonth :: Change -> Maybe Monthly
everyMonth = case _ of
  Buying _ -> Nothing
  EveryMonth change -> Just change
  ChangingRecurring _ -> Nothing
  Settling _ -> Nothing

recurringChange :: Change -> Maybe RecurringChange
recurringChange = case _ of
  Buying _ -> Nothing
  EveryMonth _ -> Nothing
  ChangingRecurring change -> Just change
  Settling _ -> Nothing

settlement :: Change -> Maybe Settlement
settlement = case _ of
  Buying _ -> Nothing
  EveryMonth _ -> Nothing
  ChangingRecurring _ -> Nothing
  Settling change -> Just change

purchaseCodec :: JsonCodec Purchase
purchaseCodec = Codec.object "Purchase" ado
  amount <- _.amount ~ required "amount_cents" Cents.codec
  installments <- _.installments ~ required "installments" Codec.int
  date <- _.date ~ required "date" Calendar.dayCodec
  account <- _.account ~ optional "account" Id.codec
  in { amount, installments, date, account }

monthlyCodec :: JsonCodec Monthly
monthlyCodec = Codec.object "Monthly" ado
  direction <- _.direction ~ required "direction" Entries.directionCodec
  amount <- _.amount ~ required "amount_cents" Cents.codec
  from <- _.from ~ required "from" Calendar.monthCodec
  until <- _.until ~ optional "until" Calendar.monthCodec
  in { direction, amount, from, until }

recurringCodec :: JsonCodec RecurringChange
recurringCodec = Codec.object "Recurring" ado
  id <- _.id ~ required "id" Id.codec
  amount <- _.amount ~ required "amount_cents" Cents.codec
  from <- _.from ~ required "from" Calendar.monthCodec
  in { id, amount, from }

settlementCodec :: JsonCodec Settlement
settlementCodec = Codec.object "Settlement" ado
  plan <- _.plan ~ required "plan_id" Id.codec
  amount <- _.amount ~ required "amount_cents" Cents.codec
  in { plan, amount }

simulationCodec :: JsonCodec Simulation
simulationCodec = Codec.object "Simulation" ado
  living <- _.living ~ required "living_cents" Cents.codec
  current <- _.current ~ required "current" outlookCodec
  changed <- _.changed ~ required "changed" outlookCodec
  cards <- _.cards ~ required "cards" (Codec.array cardCodec)
  in { living, current, changed, cards }

outlookCodec :: JsonCodec Outlook
outlookCodec = Codec.object "Outlook" ado
  months <- _.months ~ required "months" (Codec.array Months.forecastMonthCodec)
  average <- _.average ~ required "average_cents" Cents.codec
  lowest <- _.lowest ~ required "lowest_cents" Cents.codec
  negativeMonth <- _.negativeMonth ~ optional "negative_month" Calendar.monthCodec
  in { months, average, lowest, negativeMonth }

cardCodec :: JsonCodec CardOutlook
cardCodec = Codec.object "Card" ado
  account <- _.account ~ required "account" Id.codec
  name <- _.name ~ required "name" Codec.string
  dueOn <- _.dueOn ~ required "due_on" Calendar.dayCodec
  current <- _.current ~ required "current_cents" Cents.codec
  changed <- _.changed ~ required "changed_cents" Cents.codec
  in { account, name, dueOn, current, changed }
