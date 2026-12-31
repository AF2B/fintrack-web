-- | Entries that repeat every month.
module FinTrack.Server.Recurring
  ( Recurring
  , RecurringInput
  , RecurringRow
  , applyAll
  , applyOne
  , create
  , recurring
  , recurringCodec
  , remove
  , summary
  , update
  ) where

import Prelude

import Data.Codec ((~))
import Data.Codec.Argonaut (JPropCodec, JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Maybe (Maybe)
import Data.Tuple (Tuple(..))
import FinTrack.Server.Codec (optional, required)
import FinTrack.Server.Entries (MovementRow, Summary)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import FinTrack.Value.Calendar (Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Id (EntryId, RecurringId)
import FinTrack.Value.Id as Id
import Record as Record

type RecurringRow rest = MovementRow (day :: Int | rest)

-- | What a person tells about an entry that repeats.
type RecurringInput = Record (RecurringRow ())

type Recurring = Record (RecurringRow (id :: RecurringId, lastMonth :: Maybe Month))

recurring :: Request (Array Recurring)
recurring = Http.get "/recurring" recurringCodec

-- | What the entries that repeat add up to in a month.
summary :: Request Summary
summary = Http.get "/recurring/summary" Entries.summaryCodec

-- | Creates an entry that repeats.
create
  :: Maybe EntryId -- ^ the entry that starts to repeat, which is already the one of its month
  -> RecurringInput
  -> Request Unit
create source input = Http.send Post "/recurring" (Http.jsonBody (Codec.encode codec started))
  where
  started = Record.merge input { source }
  codec = Codec.object "Recurring" ado
    kept <- inputOf ~ inputProps
    from <- _.source ~ optional "source" Id.codec
    in Record.merge kept { source: from }

update :: RecurringId -> RecurringInput -> Request Unit
update id = Http.send Put (recurringPath id) <<< Http.jsonBody <<< Codec.encode codec
  where
  codec = Codec.object "Recurring" inputProps

remove :: RecurringId -> Request Unit
remove id = Http.send Delete (recurringPath id) Http.noBody

-- | Creates the entries of a month, and tells how many. One that the month already has
-- | is skipped.
applyAll :: Month -> Request Int
applyAll = applyAt "/recurring"

-- | Creates the entry of a month from a single one that repeats.
applyOne :: Month -> RecurringId -> Request Int
applyOne month id = applyAt (recurringPath id) month

applyAt :: String -> Month -> Request Int
applyAt path month = Http.ask Post address Http.noBody codec
  where
  address = Http.withQuery (path <> "/apply") [ Tuple "month" (Calendar.monthText month) ]
  codec = Codec.object "Applied" (required "created" Codec.int)

recurringPath :: RecurringId -> String
recurringPath id = "/recurring/" <> Id.toText id

inputOf :: forall rest. Record (RecurringRow rest) -> RecurringInput
inputOf input = Record.merge (Entries.movementOf input) { day: input.day }

inputProps :: JPropCodec RecurringInput
inputProps = ado
  movement <- Entries.movementOf ~ Entries.movementProps
  day <- _.day ~ required "day" Codec.int
  in Record.merge movement { day }

recurringCodec :: JsonCodec (Array Recurring)
recurringCodec = Codec.array $ Codec.object "Recurring" ado
  input <- inputOf ~ inputProps
  id <- _.id ~ required "id" Id.codec
  lastMonth <- _.lastMonth ~ optional "last_month" Calendar.monthCodec
  in Record.merge input { id, lastMonth }
