-- | Values that come from the services, in every situation of the request.
module FinTrack.Server.Remote
  ( Remote(..)
  , keepingLast
  , loaded
  ) where

import Prelude

import Control.Alt ((<|>))
import Data.Maybe (Maybe(..))
import FinTrack.Server.Failure (Failure)

-- | A value on its way. One that was read before stays on the screen when reading it
-- | again fails, along with what a person was doing there.
data Remote value
  = Loading
  | Failed Failure
  | Loaded value (Maybe Failure)

derive instance Eq value => Eq (Remote value)
derive instance Functor Remote

-- | Several values together: there is something to show once all of them are here.
instance Apply Remote where
  apply (Failed failure) _ = Failed failure
  apply _ (Failed failure) = Failed failure
  apply Loading _ = Loading
  apply _ Loading = Loading
  apply (Loaded change old) (Loaded value older) = Loaded (change value) (old <|> older)

-- | The value, once it is here.
loaded :: forall value. Remote value -> Maybe value
loaded = case _ of
  Loading -> Nothing
  Failed _ -> Nothing
  Loaded value _ -> Just value

-- | Keeps the last value while the next one loads, so that a list being filtered does
-- | not blink.
keepingLast :: forall value. Remote value -> Remote value -> Remote value
keepingLast last next = case next, last of
  Loading, Loaded _ _ -> last
  _, _ -> next
