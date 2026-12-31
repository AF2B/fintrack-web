-- | Who is using the site, and the backup of everything that they have.
module FinTrack.Server.Session
  ( Session
  , backupPath
  , restore
  , session
  , sessionCodec
  ) where

import Prelude

import Data.Codec ((~))
import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import FinTrack.Server.Codec (optional, orElse, required)
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import Web.File.File (File)
import Web.File.File as File

-- | The person. The e-mail is empty when the site has a single one.
type Session =
  { email :: String
  , shared :: Boolean -- ^ whether several people use the same data
  }

session :: Request Session
session = Http.get "/session" sessionCodec

-- | Where the backup is.
backupPath :: String
backupPath = "/backup"

-- | Replaces everything with what a file has: all of it, or none. It tells how many
-- | unfinished entries of an old backup were left out.
restore :: File -> Request Int
restore file = Http.ask Put backupPath (Http.fileBody (File.toBlob file)) codec
  where
  codec = Codec.object "Restored" (required "skipped_drafts" Codec.int)

sessionCodec :: JsonCodec Session
sessionCodec = Codec.object "Session" ado
  email <- _.email ~ required "email" Codec.string
  shared <- _.shared ~ orElse false (optional "shared" Codec.boolean)
  in { email, shared }
