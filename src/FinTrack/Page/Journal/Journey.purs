-- | The days that a person chose to look at.
module FinTrack.Page.Journal.Journey
  ( Journey
  , instantsOf
  , start
  ) where

import Prelude

import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe)
import FinTrack.Server.Journal (Instants)
import FinTrack.Value.Calendar (Day, Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Words.Journal as Words

-- | The days as the browser reports them, also while a person types one.
type Journey =
  { on :: Maybe String -- ^ nothing until a person chooses it
  , until :: String -- ^ empty for now
  , older :: Maybe Int -- ^ the place where the actions on the screen start
  }

start :: Journey
start = { on: Nothing, until: "", older: Nothing }

-- | The instants to compare, or what is wrong with the days. The first one is usually
-- | yesterday.
instantsOf
  :: { today :: Day, knownSince :: Day, month :: Month }
  -> Journey
  -> Either String Instants
instantsOf { today, knownSince, month } { on, until } =
  case fromMaybe (Just usual) (Calendar.readDay <$> on) of
    Nothing -> Left Words.noDay
    Just day
      | day < knownSince -> Left (Words.beforeJournal (Calendar.formatDay knownSince))
      | until == "" -> Right { month, on: day, until: Nothing }
      | otherwise -> case Calendar.readDay until of
          Nothing -> Left Words.noDay
          Just last
            | last < day -> Left Words.reversed
            | otherwise -> Right { month, on: day, until: Just last }
  where
  usual = max knownSince (Calendar.addDays (-1) today)
