-- | How a change that a person asked for is going.
module FinTrack.Ui.Progress
  ( Progress(..)
  , failureOf
  , isRunning
  , refusedFields
  , track
  ) where

import Prelude

import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import FinTrack.Env (AppM)
import FinTrack.Server.Failure (Failure)
import FinTrack.Server.Failure as Failure
import Halogen as H

data Progress
  = Idle
  | Running
  | Broken Failure

derive instance Eq Progress

isRunning :: Progress -> Boolean
isRunning = (_ == Running)

failureOf :: Progress -> Maybe Failure
failureOf = case _ of
  Idle -> Nothing
  Running -> Nothing
  Broken failure -> Just failure

-- | The names of the fields that the services refused.
refusedFields :: Progress -> Array String
refusedFields = maybe [] Failure.fields <<< failureOf

-- | Runs a change and shows how it goes. A second one waits for the first: pressing the
-- | button twice sends it once.
track
  :: forall state action slots output value
   . AppM (Either Failure value)
  -> (value -> H.HalogenM { progress :: Progress | state } action slots output AppM Unit)
  -> H.HalogenM { progress :: Progress | state } action slots output AppM Unit
track change finish = do
  before <- H.gets _.progress
  unless (isRunning before) do
    H.modify_ _ { progress = Running }
    result <- H.lift change
    case result of
      Left failure -> H.modify_ _ { progress = Broken failure }
      Right value -> do
        H.modify_ _ { progress = Idle }
        finish value
