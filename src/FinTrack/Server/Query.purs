-- | What the services have, shared by every part of the screen that shows it.
-- |
-- | A value is read once however many parts watch it, and read again after a change.
module FinTrack.Server.Query
  ( Query
  , Registry
  , new
  , newRegistry
  , refresh
  , refreshOld
  , retryFailed
  , staleness
  , watch
  ) where

import Prelude hiding (show)

import Control.Monad.Except (runExceptT)
import Control.Parallel (parTraverse_)
import Data.DateTime.Instant (Instant, unInstant)
import Data.Either (Either(..))
import Data.Foldable (for_, traverse_)
import Data.FoldableWithIndex (forWithIndex_)
import Data.List (head)
import Data.Map (Map)
import Data.Map as Map
import Data.Maybe (Maybe(..), isJust, isNothing, maybe)
import Data.Newtype (unwrap)
import Data.Time.Duration (Milliseconds(..))
import Data.TraversableWithIndex (traverseWithIndex)
import Effect (Effect)
import Effect.Aff (Aff, Fiber, attempt, delay, error, joinFiber, killFiber, launchAff_, launchSuspendedAff)
import Effect.Class (liftEffect)
import Effect.Now (now)
import Effect.Ref (Ref)
import Effect.Ref as Ref
import FinTrack.Server.Failure (Failure)
import FinTrack.Server.Failure as Failure
import FinTrack.Server.Http (Request)
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Server.Remote as Remote
import FinTrack.Server.Shared (Shared)
import FinTrack.Server.Shared as Shared
import Halogen.Subscription (Emitter)
import Halogen.Subscription as Subscription

-- | Every query of the site, so that a change can reach all of them, and why some of the
-- | values on the screen are old.
newtype Registry = Registry
  { members :: Ref (Array Member)
  , stale :: Shared (Map Int Failure)
  , nextEntry :: Ref Int
  }

type Member =
  { refresh :: Aff Unit
  , refreshOld :: Effect Unit
  , retryFailed :: Effect Unit
  }

-- | A kind of value, such as the sheets, each one with its key, such as the month.
newtype Query key value = Query
  { registry :: Registry
  , entries :: Ref (Map key (Entry value))
  , load :: key -> Request value
  }

type Entry value =
  { number :: Int
  , remote :: Ref (Remote value)
  , watchers :: Ref (Map Int (Remote value -> Effect Unit))
  , nextWatcher :: Ref Int
  , reading :: Ref (Maybe (Fiber Unit))
  , readAt :: Ref (Maybe Instant) -- ^ nothing when the value has to be read again
  }

newRegistry :: Effect Registry
newRegistry = do
  members <- Ref.new []
  stale <- Shared.new Map.empty
  nextEntry <- Ref.new 0
  pure (Registry { members, stale, nextEntry })

-- | Describes a kind of value, and how to read one of them.
new :: forall key value. Ord key => Registry -> (key -> Request value) -> Effect (Query key value)
new registry@(Registry { members }) load = do
  entries <- Ref.new Map.empty
  let query = Query { registry, entries, load }
  Ref.modify_ (_ <> [ memberOf query ]) members
  pure query

memberOf :: forall key value. Ord key => Query key value -> Member
memberOf query =
  { refresh: refreshQuery query
  , refreshOld: forWatched query (readIfOld query)
  , retryFailed: forWatched query \key entry -> do
      remote <- Ref.read entry.remote
      when (hasFailed remote) (void (read query key entry))
  }

-- | Tells what a value is now, and again every time that it changes. The first one who
-- | watches a value starts its request, and the last one who leaves cancels it.
watch :: forall key value. Ord key => Query key value -> key -> Emitter (Remote value)
watch query key = Subscription.makeEmitter \tell -> do
  entry <- entryOf query key
  watcher <- Ref.modify' (\next -> { state: next + 1, value: next }) entry.nextWatcher
  Ref.modify_ (Map.insert watcher tell) entry.watchers
  tell =<< Ref.read entry.remote
  readIfOld query key entry
  pure (leave query entry watcher)

-- | Tells why a value on the screen may be old, and nothing once all of them are new.
staleness :: Registry -> Emitter (Maybe Failure)
staleness (Registry { stale }) = head <<< Map.values <$> Shared.watch stale

-- | Reads again everything that is on the screen, and forgets the rest. It ends when
-- | the new values are there.
refresh :: Registry -> Aff Unit
refresh (Registry { members }) = do
  every <- liftEffect (Ref.read members)
  parTraverse_ _.refresh every

-- | Tries again everything that failed: the cause is usually the same.
retryFailed :: Registry -> Effect Unit
retryFailed (Registry { members }) = traverse_ _.retryFailed =<< Ref.read members

-- | Reads again what has been on the screen for a while.
refreshOld :: Registry -> Effect Unit
refreshOld (Registry { members }) = traverse_ _.refreshOld =<< Ref.read members

entryOf :: forall key value. Ord key => Query key value -> key -> Effect (Entry value)
entryOf (Query query) key = do
  known <- Map.lookup key <$> Ref.read query.entries
  case known of
    Just entry -> pure entry
    Nothing -> do
      forgetUnwatched isEntryOld query.entries -- a person who types a search leaves many behind
      entry <- newEntry query.registry
      Ref.modify_ (Map.insert key entry) query.entries
      pure entry

newEntry :: forall value. Registry -> Effect (Entry value)
newEntry (Registry { nextEntry }) = do
  number <- Ref.modify' (\next -> { state: next + 1, value: next }) nextEntry
  remote <- Ref.new Loading
  watchers <- Ref.new Map.empty
  nextWatcher <- Ref.new 0
  reading <- Ref.new Nothing
  readAt <- Ref.new Nothing
  pure { number, remote, watchers, nextWatcher, reading, readAt }

leave :: forall key value. Query key value -> Entry value -> Int -> Effect Unit
leave (Query { registry: Registry { stale } }) entry watcher = do
  Ref.modify_ (Map.delete watcher) entry.watchers
  whenUnwatched (cancel entry)
  -- A page leaves in the middle of a drawing: what it changes is only drawn after it.
  launchAff_ do
    delay (Milliseconds 0.0)
    liftEffect (whenUnwatched (Shared.modify (Map.delete entry.number) stale))
  where
  whenUnwatched act = do
    watchers <- Ref.read entry.watchers
    when (Map.isEmpty watchers) act

cancel :: forall value. Entry value -> Effect Unit
cancel entry = do
  reading <- Ref.read entry.reading
  for_ reading (launchAff_ <<< killFiber (error "nobody waits for this value"))
  Ref.write Nothing entry.reading

readIfOld :: forall key value. Query key value -> key -> Entry value -> Effect Unit
readIfOld query key entry = do
  reading <- Ref.read entry.reading
  isOld <- isEntryOld entry
  when (isOld && isNothing reading) (void (read query key entry))

isEntryOld :: forall value. Entry value -> Effect Boolean
isEntryOld entry = do
  readAt <- Ref.read entry.readAt
  moment <- now
  pure (maybe true (\before -> age before moment > freshFor) readAt)
  where
  age before moment = unwrap (unInstant moment) - unwrap (unInstant before)

-- | For how many milliseconds a value is good enough to be shown without reading it
-- | again.
freshFor :: Number
freshFor = 30000.0

read :: forall key value. Query key value -> key -> Entry value -> Effect (Fiber Unit)
read (Query query) key entry = do
  cancel entry
  last <- Ref.read entry.remote
  when (isNothing (Remote.loaded last)) (show entry Loading)
  fiber <- launchSuspendedAff do
    result <- persistently (runExceptT (query.load key))
    liftEffect (settle query.registry entry result)
  Ref.write (Just fiber) entry.reading
  launchAff_ (void (attempt (joinFiber fiber)))
  pure fiber

settle :: forall value. Registry -> Entry value -> Either Failure value -> Effect Unit
settle (Registry { stale }) entry result = do
  Ref.write Nothing entry.reading
  last <- Ref.read entry.remote
  case result, Remote.loaded last of
    Right value, _ -> do
      moment <- now
      Ref.write (Just moment) entry.readAt
      Shared.modify (Map.delete entry.number) stale
      show entry (Loaded value Nothing)
    Left failure, Just value -> do
      Shared.modify (Map.insert entry.number failure) stale
      show entry (Loaded value (Just failure))
    Left failure, Nothing -> show entry (Failed failure)

show :: forall value. Entry value -> Remote value -> Effect Unit
show entry remote = do
  Ref.write remote entry.remote
  watchers <- Ref.read entry.watchers
  for_ watchers (_ $ remote)

-- | Tries again a request that failed for a reason that may pass.
persistently :: forall value. Aff (Either Failure value) -> Aff (Either Failure value)
persistently request = go firstWait
  where
  go wait = do
    result <- request
    case result of
      Left failure | Failure.mayPass failure && wait <= lastWait -> do
        delay (Milliseconds wait)
        go (wait * 2.0)
      Left failure -> pure (Left failure)
      Right value -> pure (Right value)

firstWait :: Number
firstWait = 1000.0

lastWait :: Number
lastWait = 2000.0

refreshQuery :: forall key value. Ord key => Query key value -> Aff Unit
refreshQuery query@(Query { entries }) = do
  liftEffect (forgetUnwatched (const (pure true)) entries)
  known <- liftEffect (Ref.read entries)
  fibers <- liftEffect (traverseWithIndex (read query) known)
  traverse_ (attempt <<< joinFiber) fibers

-- | Does something to every value that is on the screen.
forWatched
  :: forall key value
   . Query key value
  -> (key -> Entry value -> Effect Unit)
  -> Effect Unit
forWatched (Query { entries }) act = do
  known <- Ref.read entries
  forWithIndex_ known \key entry -> do
    watchers <- Ref.read entry.watchers
    unless (Map.isEmpty watchers) (act key entry)

hasFailed :: forall value. Remote value -> Boolean
hasFailed = case _ of
  Loading -> false
  Failed _ -> true
  Loaded _ failure -> isJust failure

-- | Drops the values that no part of the screen shows, when they also meet a condition.
forgetUnwatched
  :: forall key value
   . Ord key
  => (Entry value -> Effect Boolean)
  -> Ref (Map key (Entry value))
  -> Effect Unit
forgetUnwatched condition entries = do
  known <- Ref.read entries
  forWithIndex_ known \key entry -> do
    watchers <- Ref.read entry.watchers
    isMet <- condition entry
    when (isMet && Map.isEmpty watchers) (Ref.modify_ (Map.delete key) entries)
