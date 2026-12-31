-- | Values that change while a person looks at them, put together. Every one of them
-- | tells its value at once, and again when it changes.
module FinTrack.Server.Live
  ( keepingLast
  , switch
  , whenLoaded
  ) where

import Prelude

import Data.Foldable (for_)
import Data.Maybe (Maybe(..), maybe)
import Effect.Ref as Ref
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Server.Remote as Remote
import Halogen.Subscription (Emitter)
import Halogen.Subscription as Subscription

-- | A value that depends on another one, such as the sheet of the chosen month. The old
-- | one is left only after the new one starts, so what both need is not read twice.
switch :: forall a b. Emitter a -> (a -> Emitter b) -> Emitter b
switch source next = Subscription.makeEmitter \tell -> do
  inner <- Ref.new Nothing
  let
    leave = Ref.read inner >>= \last -> for_ last Subscription.unsubscribe
    follow value = do
      started <- Subscription.subscribe (next value) tell
      leave
      Ref.write (Just started) inner
  outer <- Subscription.subscribe source follow
  pure (Subscription.unsubscribe outer *> leave)

-- | A value that can only be read once another one is here.
whenLoaded
  :: forall a b
   . Emitter (Remote a)
  -> (a -> Emitter (Remote b))
  -> Emitter (Remote b)
whenLoaded source next = switch source case _ of
  Loading -> pure Loading
  Failed failure -> pure (Failed failure)
  Loaded value _ -> next value

-- | Shows the last value while the next one loads, as long as both are about the same
-- | thing: a list being filtered does not blink, and never shows the one of another month.
keepingLast
  :: forall subject a
   . Eq subject
  => Emitter { subject :: subject, remote :: Remote a }
  -> Emitter (Remote a)
keepingLast source = maybe Loading _.remote <$> Subscription.fold keep source Nothing
  where
  keep next = case _ of
    Just last | last.subject == next.subject ->
      Just next { remote = Remote.keepingLast last.remote next.remote }
    _ -> Just next
