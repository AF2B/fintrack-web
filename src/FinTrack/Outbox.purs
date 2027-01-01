-- | Entries written without a network. They wait in this browser, each one with the key that
-- | makes the services record it once, until they can be sent.
module FinTrack.Outbox
  ( Outbox
  , Waiting
  , drop
  , empty
  , forgive
  , isOf
  , keep
  , open
  , ready
  , refuse
  , setSending
  ) where

import Prelude

import Data.Array as Array
import Data.Codec ((~))
import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Map (Map)
import Data.Map as Map
import Data.Maybe (Maybe(..), fromMaybe)
import Effect (Effect)
import FinTrack.Server.Codec (required)
import FinTrack.Server.Entries (Entry)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Failure (Failure)
import FinTrack.Server.Shared (Shared)
import FinTrack.Server.Shared as Shared
import FinTrack.Storage as Storage
import FinTrack.Value.Id (RequestKey)
import FinTrack.Value.Id as Id

-- | An entry that the services do not have yet.
type Waiting = { key :: RequestKey, entry :: Entry }

type Outbox =
  { person :: Maybe String -- ^ the e-mail of whose entries these are
  , waiting :: Array Waiting
  , refused :: Map RequestKey Failure -- ^ why the services did not take some of them
  , isSending :: Boolean
  }

empty :: Outbox
empty = { person: Nothing, waiting: [], refused: Map.empty, isSending: false }

isOf :: String -> Outbox -> Boolean
isOf person outbox = outbox.person == Just person

-- | The entries worth sending: the refused ones wait for the person.
ready :: Outbox -> Array Waiting
ready { waiting, refused } = Array.filter (\{ key } -> not (Map.member key refused)) waiting

-- | Brings what a person left waiting. Two people may use the same browser.
open :: String -> Shared Outbox -> Effect Unit
open person shared = do
  waiting <- load person
  Shared.write empty { person = Just person, waiting = waiting } shared

-- | Keeps an entry, in the place of the one with the same key. It tells whether the browser
-- | accepted it: otherwise the entry would be lost.
keep :: Waiting -> Shared Outbox -> Effect Boolean
keep one = change one.key \waiting ->
  case Array.findIndex (\{ key } -> key == one.key) waiting of
    Just index -> fromMaybe waiting (Array.updateAt index one waiting)
    Nothing -> Array.snoc waiting one

-- | Takes an entry out: the services have it, or the person gave up on it.
drop :: RequestKey -> Shared Outbox -> Effect Unit
drop key = void <<< change key (Array.filter (\one -> one.key /= key))

-- | Another tab may have changed what waits: the browser has the last word.
change :: RequestKey -> (Array Waiting -> Array Waiting) -> Shared Outbox -> Effect Boolean
change key how shared = do
  outbox <- Shared.read shared
  case outbox.person of
    Nothing -> pure false
    Just person -> do
      waiting <- how <$> load person
      isKept <- Storage.save (place person) (Codec.array waitingCodec) waiting
      when isKept $ Shared.write
        outbox { waiting = waiting, refused = Map.delete key outbox.refused }
        shared
      pure isKept

-- | Says why the services did not take an entry.
refuse :: RequestKey -> Failure -> Shared Outbox -> Effect Unit
refuse key failure = Shared.modify \outbox ->
  outbox { refused = Map.insert key failure outbox.refused }

-- | Makes every refused entry worth sending again.
forgive :: Shared Outbox -> Effect Unit
forgive = Shared.modify _ { refused = Map.empty }

setSending :: Boolean -> Shared Outbox -> Effect Unit
setSending isSending = Shared.modify _ { isSending = isSending }

load :: String -> Effect (Array Waiting)
load person = fromMaybe [] <$> Storage.load (place person) (Codec.array waitingCodec)

place :: String -> String
place person = "fintrack.outbox." <> person

waitingCodec :: JsonCodec Waiting
waitingCodec = Codec.object "Waiting" ado
  key <- _.key ~ required "key" Id.codec
  entry <- _.entry ~ required "entry" Entries.entryCodec
  in { key, entry }
