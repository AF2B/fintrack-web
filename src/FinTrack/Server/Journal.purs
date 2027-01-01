-- | What a person did to the entries, and how a month was on another day.
module FinTrack.Server.Journal
  ( Action
  , Comparison
  , Difference
  , Instants
  , Journal
  , compared
  , comparisonCodec
  , journal
  , journalCodec
  , undo
  ) where

import Prelude

import Data.Codec ((~))
import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Maybe (Maybe, maybe)
import Data.Tuple (Tuple(..))
import FinTrack.Server.Codec (optional, required)
import FinTrack.Server.Entries (Entry, Sheet, Summary)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import FinTrack.Value.Calendar (Day, Moment, Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Id (ActionId, EntryId)
import FinTrack.Value.Id as Id

-- | An entry on both sides of a change. It has nothing where it did not exist.
type Difference = { id :: EntryId, before :: Maybe Entry, after :: Maybe Entry }

-- | Everything that a person changed at once.
type Action =
  { id :: ActionId
  , at :: Moment
  , created :: Int
  , changed :: Int
  , removed :: Int
  , canUndo :: Boolean -- ^ no later action touched the same entries
  , entries :: Array Difference -- ^ some of them
  }

type Journal =
  { knownSince :: Day
  , actions :: Array Action -- ^ the newest first
  , next :: Maybe Int -- ^ where the older ones start
  }

-- | A month at the end of a day, and at the end of another one or now.
type Instants = { month :: Month, on :: Day, until :: Maybe Day }

type Comparison =
  { knownSince :: Day
  , before :: Sheet
  , after :: Summary
  , differences :: Array Difference
  }

-- | Reads the actions, from the newest or from a place.
journal :: Maybe Int -> Request Journal
journal place = Http.get (Http.withQuery "/transactions/journal" from) journalCodec
  where
  from = maybe [] (\before -> [ Tuple "before" (show before) ]) place

-- | Reads how a month was.
compared :: Instants -> Request Comparison
compared { month, on, until } =
  Http.get (Http.withQuery "/transactions/journal/month" query) comparisonCodec
  where
  query = [ Tuple "month" (Calendar.monthText month), Tuple "on" (Calendar.dayText on) ]
    <> maybe [] (\day -> [ Tuple "until" (Calendar.dayText day) ]) until

-- | Puts the entries of an action back as they were before it.
undo :: ActionId -> Request Unit
undo id = Http.send Post ("/transactions/journal/" <> Id.toText id <> "/undo") Http.noBody

journalCodec :: JsonCodec Journal
journalCodec = Codec.object "Journal" ado
  knownSince <- _.knownSince ~ required "known_since" Calendar.dayCodec
  actions <- _.actions ~ required "actions" (Codec.array actionCodec)
  next <- _.next ~ optional "next" Codec.int
  in { knownSince, actions, next }

actionCodec :: JsonCodec Action
actionCodec = Codec.object "Action" ado
  id <- _.id ~ required "id" Id.codec
  at <- _.at ~ required "at" Calendar.momentCodec
  created <- _.created ~ required "created" Codec.int
  changed <- _.changed ~ required "changed" Codec.int
  removed <- _.removed ~ required "removed" Codec.int
  canUndo <- _.canUndo ~ required "can_undo" Codec.boolean
  entries <- _.entries ~ required "entries" (Codec.array differenceCodec)
  in { id, at, created, changed, removed, canUndo, entries }

differenceCodec :: JsonCodec Difference
differenceCodec = Codec.object "Difference" ado
  id <- _.id ~ required "id" Id.codec
  before <- _.before ~ optional "before" Entries.entryCodec
  after <- _.after ~ optional "after" Entries.entryCodec
  in { id, before, after }

comparisonCodec :: JsonCodec Comparison
comparisonCodec = Codec.object "Comparison" ado
  knownSince <- _.knownSince ~ required "known_since" Calendar.dayCodec
  before <- _.before ~ required "before" Entries.sheetCodec
  after <- _.after ~ required "after" Entries.summaryCodec
  differences <- _.differences ~ required "differences" (Codec.array differenceCodec)
  in { knownSince, before, after, differences }
