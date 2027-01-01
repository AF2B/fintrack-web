-- | Records new entries, now or once there is a network again.
module FinTrack.Delivery
  ( deliver
  , deliverAll
  , keepDelivering
  , record
  , welcome
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Time.Duration (Milliseconds(..))
import Effect.Aff (delay)
import Effect.Aff.Class (liftAff)
import Effect.Class (liftEffect)
import FinTrack.Env (AppM)
import FinTrack.Env as Env
import FinTrack.Outbox (Waiting)
import FinTrack.Outbox as Outbox
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Failure (Failure)
import FinTrack.Server.Failure as Failure
import FinTrack.Server.Http (Request)
import FinTrack.Server.Http as Http
import FinTrack.Server.Query as Query
import FinTrack.Server.Session as Session
import FinTrack.Server.Shared as Shared
import FinTrack.Value.Calendar as Calendar

-- | Records a new entry and shows its month. Without a network the entry waits in this
-- | browser, and the month on the screen stays: the other one cannot be read.
record :: Waiting -> AppM (Either Failure Unit)
record one = do
  { outbox } <- ask
  result <- Env.send (create one)
  case result of
    Right _ -> do
      liftEffect (Outbox.drop one.key outbox)
      Right <$> Env.chooseMonth (Calendar.monthOf one.entry.date)
    Left failure
      | Failure.isUnreachable failure -> do
          isKept <- liftEffect (Outbox.keep one outbox)
          pure (if isKept then Right unit else Left failure)
      | otherwise -> pure (Left failure)

-- | Brings what a person left waiting, the first time that the site knows who it is.
welcome :: String -> AppM Unit
welcome person = do
  { outbox } <- ask
  before <- liftEffect (Shared.read outbox)
  unless (Outbox.isOf person before) do
    liftEffect (Outbox.open person outbox)
    deliver

-- | Tries to send what waits, and to read again what could not be read.
deliver :: AppM Unit
deliver = do
  { isOffline, outbox, registry } <- ask
  before <- liftEffect (Shared.read outbox)
  hasFailed <- liftEffect (Shared.read isOffline)
  unless (before.isSending || (Array.null (Outbox.ready before) && not hasFailed)) do
    liftEffect (Outbox.setSending true outbox)
    session <- Env.attempt (Http.inTime Session.session)
    case session of
      Left _ -> pure unit
      Right { email } -> do
        -- Somebody else may have signed in meanwhile: the entries are not theirs.
        when (Outbox.isOf email before) (sendEach (Outbox.ready before))
        liftAff (Query.refresh registry)
    liftEffect (Outbox.setSending false outbox)

-- | Sends the refused entries too: what refused them may be gone.
deliverAll :: AppM Unit
deliverAll = do
  { outbox } <- ask
  liftEffect (Outbox.forgive outbox)
  deliver

-- | Tries from time to time, while there is a reason to. It never ends.
keepDelivering :: AppM Unit
keepDelivering = do
  liftAff (delay betweenAttempts)
  deliver
  keepDelivering

betweenAttempts :: Milliseconds
betweenAttempts = Milliseconds 30000.0

-- | Sends one at a time, in the order that the person wrote them, until something that is
-- | not about an entry goes wrong.
sendEach :: Array Waiting -> AppM Unit
sendEach entries = case Array.uncons entries of
  Nothing -> pure unit
  Just { head, tail } -> do
    { outbox } <- ask
    result <- Env.attempt (create head)
    case result of
      Right _ -> do
        liftEffect (Outbox.drop head.key outbox)
        sendEach tail
      Left failure -> when (Failure.isAboutRequest failure) do
        liftEffect (Outbox.refuse head.key failure outbox)
        sendEach tail

-- | The key makes it safe to send again what may have arrived.
create :: Waiting -> Request Unit
create { key, entry } = Http.inTime (void (Entries.create key entry))
