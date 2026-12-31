-- | Pictures and documents that prove an entry.
module FinTrack.Server.Receipts
  ( address
  , remove
  , save
  ) where

import Prelude

import Promise.Aff (Promise, toAffE)
import Effect (Effect)
import Effect.Aff.Class (liftAff)
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import FinTrack.Value.Id (EntryId)
import FinTrack.Value.Id as Id
import Web.File.Blob (Blob)
import Web.File.File (File)

-- | Where the browser finds the receipt of an entry.
address :: EntryId -> String
address = Http.addressOf <<< receiptPath

-- | Keeps the receipt of an entry. The camera of a phone takes several megabytes, so a
-- | picture is made smaller first, which also leaves out where it was taken.
save :: EntryId -> File -> Request Unit
save entry file = do
  smaller <- liftAff (toAffE (shrinkImpl file))
  Http.send Put (receiptPath entry) (Http.fileBody smaller)

remove :: EntryId -> Request Unit
remove entry = Http.send Delete (receiptPath entry) Http.noBody

receiptPath :: EntryId -> String
receiptPath entry = "/transactions/" <> Id.toText entry <> "/receipt"

-- | The smaller picture, or the same file when it is not a picture that the browser
-- | can read. It never fails.
foreign import shrinkImpl :: File -> Effect (Promise Blob)
