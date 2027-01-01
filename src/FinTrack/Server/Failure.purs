-- | Why a request did not work.
module FinTrack.Server.Failure
  ( Failure(..)
  , FileLine
  , Refusal
  , code
  , fields
  , isAboutRequest
  , isUnreachable
  , mayPass
  ) where

import Prelude

import Data.Array (notElem)
import Data.Maybe (Maybe(..))

-- | Everything that can go wrong between the site and the services.
data Failure
  = Refused Refusal
  | Unreachable -- ^ the network failed before an answer came
  | Unreadable -- ^ the answer is not the one that the site knows
  | ChangedFile -- ^ a file is not the one that the person chose anymore

derive instance Eq Failure

-- | What the services say about a request that they did not accept.
type Refusal =
  { status :: Int
  , code :: Maybe String
  , requestId :: Maybe String
  , fields :: Array String
  , lines :: Array FileLine
  }

-- | A place in a file with something to be fixed. Line zero means the whole file.
type FileLine = { source :: String, line :: Int, column :: String }

-- | The code that names the reason, when the services gave one.
code :: Failure -> Maybe String
code = case _ of
  Refused refusal -> refusal.code
  Unreachable -> Nothing
  Unreadable -> Nothing
  ChangedFile -> Nothing

-- | The names of the refused fields.
fields :: Failure -> Array String
fields = case _ of
  Refused refusal -> refusal.fields
  Unreachable -> []
  Unreadable -> []
  ChangedFile -> []

-- | Whether the same request may work in a moment.
mayPass :: Failure -> Boolean
mayPass = case _ of
  Refused refusal -> refusal.status >= firstServerError
  Unreachable -> true
  Unreadable -> false
  ChangedFile -> false

-- | Whether the network failed.
isUnreachable :: Failure -> Boolean
isUnreachable = case _ of
  Unreachable -> true
  Refused _ -> false
  Unreadable -> false
  ChangedFile -> false

-- | Whether the services read the request and refused what it has: sending it again as it is
-- | changes nothing. Who the person is and how busy the services are is not about the request.
isAboutRequest :: Failure -> Boolean
isAboutRequest = case _ of
  Refused { status } -> status < firstServerError && status `notElem` refusedForNow
  Unreachable -> false
  Unreadable -> false
  ChangedFile -> false

-- | The person has to sign in again, may not do this from here, or asked too much at once.
refusedForNow :: Array Int
refusedForNow = [ 401, 403, 408, 429 ]

firstServerError :: Int
firstServerError = 500
