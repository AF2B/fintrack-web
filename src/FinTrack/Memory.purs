-- | What the browser keeps of the services, so that an entry can be written without a
-- | network: who the person is, the months, the categories and the accounts.
module FinTrack.Memory
  ( Kept(..)
  , forget
  , remembered
  , rememberedSession
  ) where

import Prelude

import Control.Monad.Except (ExceptT(..), runExceptT)
import Data.Codec.Argonaut (JsonCodec)
import Data.Either (Either(..))
import Data.Foldable (for_, traverse_)
import Data.Maybe (Maybe(..))
import Effect (Effect)
import Effect.Class (liftEffect)
import FinTrack.Server.Failure as Failure
import FinTrack.Server.Http (Request)
import FinTrack.Server.Http as Http
import FinTrack.Server.Session (Session)
import FinTrack.Server.Session as Session
import FinTrack.Server.Shared (Shared)
import FinTrack.Server.Shared as Shared
import FinTrack.Storage as Storage

-- | What is kept, besides who the person is.
data Kept = Accounts | Categories | Months

everyKept :: Array Kept
everyKept = [ Accounts, Categories, Months ]

-- | Reads a value of the services and keeps it. Without a network it is the one of the
-- | last time.
remembered
  :: forall value
   . Shared Boolean -- ^ becomes true when the services cannot be reached
  -> Kept
  -> JsonCodec value
  -> Request value
  -> Request value
remembered isOffline kept = recalled isOffline (placeOf kept)

recalled :: forall value. Shared Boolean -> String -> JsonCodec value -> Request value -> Request value
recalled isOffline place codec request = ExceptT do
  result <- runExceptT (Http.inTime request)
  liftEffect case result of
    Right value -> do
      void (Storage.save place codec value)
      tell false
      pure result
    Left failure
      | Failure.isUnreachable failure -> do
          last <- Storage.load place codec
          case last of
            Just value -> Right value <$ tell true
            Nothing -> pure result
      | otherwise -> pure result
  where
  tell isNow = do
    before <- Shared.read isOffline
    when (before /= isNow) (Shared.write isNow isOffline)

-- | Reads who the person is. What another one left in the same browser is forgotten.
rememberedSession :: Shared Boolean -> Request Session
rememberedSession isOffline = do
  before <- liftEffect (Storage.load sessionPlace Session.sessionCodec)
  now <- recalled isOffline sessionPlace Session.sessionCodec Session.session
  liftEffect $ for_ before \{ email } ->
    when (email /= now.email) forgetKept
  pure now

-- | Forgets everything: the person is leaving, and the browser may be of somebody else.
forget :: Effect Unit
forget = Storage.remove sessionPlace *> forgetKept

forgetKept :: Effect Unit
forgetKept = traverse_ (Storage.remove <<< placeOf) everyKept

sessionPlace :: String
sessionPlace = "fintrack.memory.session"

placeOf :: Kept -> String
placeOf = case _ of
  Accounts -> "fintrack.memory.accounts"
  Categories -> "fintrack.memory.categories"
  Months -> "fintrack.memory.months"
