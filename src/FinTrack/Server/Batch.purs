-- | Entries that come from a file, which a person reviews before they are recorded.
module FinTrack.Server.Batch
  ( ReviewedEntry
  , UnknownAccount
  , record
  , review
  , reviewCodec
  ) where

import Prelude

import Data.Codec ((~))
import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Maybe (Maybe)
import FinTrack.Server.Codec (optional, required)
import FinTrack.Server.Entries (Entry, EntryRow)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import FinTrack.Value.Id (RequestKey)
import Record as Record
import Web.File.File (File)

-- | The name of an account that only the file knows. The note is the one that the entry
-- | keeps once the account exists.
type UnknownAccount = { name :: String, note :: String }

type ReviewedEntry = Record
  ( EntryRow
      ( repeats :: Maybe String -- ^ the entry of the sheet that seems to be the same
      , closed :: Boolean -- ^ whether its month is closed
      , unknownAccount :: Maybe UnknownAccount
      )
  )

-- | Reads files, and records nothing.
review :: Array File -> Request (Array ReviewedEntry)
review files = Http.ask Post "/transactions/review" (Http.filesBody files) reviewCodec

-- | Records all the entries, or none.
record :: RequestKey -> Array Entry -> Request Unit
record key =
  Http.send Post "/transactions/batch" <<< Http.once key <<< Http.jsonBody <<< Codec.encode codec
  where
  codec = Codec.object "Batch" (required "entries" (Codec.array Entries.entryCodec))

reviewCodec :: JsonCodec (Array ReviewedEntry)
reviewCodec = Codec.object "Review" (required "entries" (Codec.array reviewedCodec))

reviewedCodec :: JsonCodec ReviewedEntry
reviewedCodec = Codec.object "Reviewed entry" ado
  entry <- Entries.entryOf ~ Entries.entryProps
  repeats <- _.repeats ~ optional "repeats" Codec.string
  closed <- _.closed ~ required "closed" Codec.boolean
  unknownAccount <- _.unknownAccount ~ optional "unknown_account" unknownCodec
  in Record.merge entry { repeats, closed, unknownAccount }

unknownCodec :: JsonCodec UnknownAccount
unknownCodec = Codec.object "Account" ado
  name <- _.name ~ required "name" Codec.string
  note <- _.note ~ required "note" Codec.string
  in { name, note }
