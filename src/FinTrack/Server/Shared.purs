-- | A value that several parts of the screen read and change.
module FinTrack.Server.Shared
  ( Shared
  , modify
  , new
  , read
  , watch
  , write
  ) where

import Prelude

import Effect (Effect)
import Effect.Ref (Ref)
import Effect.Ref as Ref
import Halogen.Subscription (Emitter, SubscribeIO)
import Halogen.Subscription as Subscription

newtype Shared value = Shared { current :: Ref value, changes :: SubscribeIO value }

new :: forall value. value -> Effect (Shared value)
new value = do
  current <- Ref.new value
  changes <- Subscription.create
  pure (Shared { current, changes })

read :: forall value. Shared value -> Effect value
read (Shared { current }) = Ref.read current

write :: forall value. value -> Shared value -> Effect Unit
write value (Shared { current, changes }) = do
  Ref.write value current
  Subscription.notify changes.listener value

modify :: forall value. (value -> value) -> Shared value -> Effect Unit
modify change shared = do
  value <- read shared
  write (change value) shared

-- | Tells the value now, and again every time that it changes.
watch :: forall value. Shared value -> Emitter value
watch shared@(Shared { changes }) = Subscription.makeEmitter \tell -> do
  tell =<< read shared
  subscription <- Subscription.subscribe changes.emitter tell
  pure (Subscription.unsubscribe subscription)
