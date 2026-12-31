-- | Looks for the QR code of a coupon with the camera.
module FinTrack.Part.Coupon.Camera
  ( Output(..)
  , Slot
  , canReadCodes
  , view
  ) where

import Prelude

import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Effect (Effect)
import Effect.Class (class MonadEffect)
import FinTrack.Ui.Html (css)
import FinTrack.Words.Coupons as Words
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Properties as HP
import Halogen.HTML.Properties.ARIA as ARIA
import Halogen.Subscription as Subscription
import Type.Proxy (Proxy(..))
import Web.HTML.HTMLElement (HTMLElement)

newtype Output = Found String -- ^ the link of the code

type Slot = forall query. H.Slot query Output Unit

data State
  = Looking
  | Refused -- ^ there is no camera, or the person did not allow it

data Action
  = Start
  | See String
  | GiveUp

-- | Shows what the camera sees. It is turned off as soon as this leaves the screen.
view
  :: forall action slots m
   . MonadEffect m
  => (Output -> action)
  -> H.ComponentHTML action (camera :: Slot | slots) m
view = HH.slot (Proxy @"camera") unit component unit

component :: forall query input m. MonadEffect m => H.Component query input Output m
component = H.mkComponent
  { initialState: \_ -> Looking
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Start }
  }

handle :: forall slots m. MonadEffect m => Action -> H.HalogenM State Action slots Output m Unit
handle = case _ of
  Start -> do
    video <- H.getHTMLElementRef videoRef
    for_ video \screen -> H.subscribe $ Subscription.makeEmitter \tell ->
      lookImpl screen (tell <<< See) (tell GiveUp)
  See link -> H.raise (Found link)
  GiveUp -> H.put Refused

videoRef :: H.RefLabel
videoRef = H.RefLabel "video"

render :: forall widget action. State -> HH.HTML widget action
render = case _ of
  Refused -> HH.p [ ARIA.role "alert" ] [ HH.text Words.cameraFailed ]
  Looking -> HH.figure [ css "camera" ]
    [ HH.video
        [ HP.ref videoRef
        , HP.muted true
        , HP.attr (HH.AttrName "playsinline") ""
        , ARIA.label Words.camera
        ]
        []
    , HH.figcaption_ [ HH.text Words.aim ]
    ]

-- | Whether the browser reads codes, and may use the camera at this address.
foreign import canReadCodes :: Effect Boolean

-- | Starts to look, and gives what stops it.
foreign import lookImpl
  :: HTMLElement
  -> (String -> Effect Unit) -- ^ receives the link of the first code that has one
  -> Effect Unit -- ^ runs when the camera cannot be used
  -> Effect (Effect Unit)
