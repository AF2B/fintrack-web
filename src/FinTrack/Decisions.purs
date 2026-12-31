-- | Decisions that a person is trying out. They live only in the browser: nothing here is
-- | recorded.
module FinTrack.Decisions
  ( Decision
  , Decisions
  , Listed
  , Problem(..)
  , add
  , list
  , monthsChoices
  , none
  , remove
  , scenario
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Data.Tuple (Tuple(..))
import FinTrack.Server.Simulation (Change(..), Scenario)
import FinTrack.Server.Simulation as Simulation
import FinTrack.Value.Calendar (Day, Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)

type Decision = { number :: Int, label :: String, change :: Change }

type Decisions =
  { months :: Int
  , living :: Maybe Cents -- ^ day-to-day spending of a month; nothing uses the average
  , made :: Array Decision
  }

-- | Why a decision does not count.
data Problem
  = RefusedNow -- ^ the services do not accept it anymore
  | TooLate -- ^ it starts after the period

derive instance Eq Problem

type Listed = { number :: Int, label :: String, change :: Change, problem :: Maybe Problem }

none :: Decisions
none = { months: usualMonths, living: Nothing, made: [] }

usualMonths :: Int
usualMonths = 12

-- | For how many months a person can look ahead.
monthsChoices :: Array Int
monthsChoices = [ 6, 12, 24 ]

-- | Adds a decision. A plan is paid off only once, so the last amount wins.
add :: String -> Change -> Decisions -> Decisions
add label change decisions = decisions { made = Array.snoc others { number, label, change } }
  where
  others = Array.filter (not <<< isSameSettlement change <<< _.change) decisions.made
  number = Array.foldl (\highest known -> max highest known.number) 0 decisions.made + 1

isSameSettlement :: Change -> Change -> Boolean
isSameSettlement one other = settledPlan one == settledPlan other && settledPlan one /= Nothing
  where
  settledPlan = case _ of
    Buying _ -> Nothing
    EveryMonth _ -> Nothing
    ChangingRecurring _ -> Nothing
    Settling { plan } -> Just plan

remove :: Int -> Decisions -> Decisions
remove number decisions = decisions { made = Array.filter ((_ /= number) <<< _.number) decisions.made }

-- | What the services simulate, seen from a day.
scenario :: Day -> Decisions -> Scenario
scenario today { months, living, made } = { months, living, changes: map (fromToday today <<< _.change) made }

-- | A purchase of a day that has passed would happen today.
fromToday :: Day -> Change -> Change
fromToday today = case _ of
  Buying purchase -> Buying purchase { date = max today purchase.date }
  EveryMonth change -> EveryMonth change
  ChangingRecurring change -> ChangingRecurring change
  Settling change -> Settling change

-- | The decisions as a person sees them, with what is wrong with each one.
list
  :: Day
  -> Array String -- ^ the fields that the services refused
  -> Decisions
  -> Array Listed
list today refused { months, made } = map listed (Array.zip made (Simulation.changeFields (map _.change made)))
  where
  lastMonth = Calendar.addMonths (months - 1) (Calendar.monthOf today)
  listed (Tuple { number, label, change } field) =
    { number, label, change: fromToday today change, problem: problemOf field change }
  problemOf field change
    | field `Array.elem` refused = Just RefusedNow
    | startOf today change > lastMonth = Just TooLate
    | otherwise = Nothing

startOf :: Day -> Change -> Month
startOf today = case _ of
  Buying { date } -> Calendar.monthOf date
  EveryMonth { from } -> from
  ChangingRecurring { from } -> from
  Settling _ -> Calendar.monthOf today
