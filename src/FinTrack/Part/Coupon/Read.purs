-- | Reads a coupon from the camera, from a link or from a file. Nothing is recorded yet.
module FinTrack.Part.Coupon.Read
  ( Output(..)
  , Slot
  , open
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import Data.String as String
import Effect.Class (liftEffect)
import FinTrack.Env (AppM)
import FinTrack.Env as Env
import FinTrack.Part.Coupon.Camera as Camera
import FinTrack.Server.Coupons (Review)
import FinTrack.Server.Coupons as Coupons
import FinTrack.Server.Failure as Failure
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Dialog as Dialog
import FinTrack.Ui.Field as Field
import FinTrack.Ui.FileKinds as FileKinds
import FinTrack.Ui.Html (css, maybeHtml, whenHtml)
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Progress (Progress(..))
import FinTrack.Ui.Progress as Progress
import FinTrack.Ui.Upload as Upload
import FinTrack.Words.Coupons as Words
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Files as Files
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Type.Proxy (Proxy(..))
import Web.Event.Event (Event)
import Web.Event.Event as Event

data Output
  = Closed
  | Read Review

type Slot = forall query. H.Slot query Output Unit

type State =
  { link :: String
  , isLooking :: Boolean
  , hasCamera :: Boolean
  , progress :: Progress -- ^ of the link
  }

data Action
  = Open
  | Leave
  | Type String
  | Submit Event
  | ToggleCamera
  | See Camera.Output
  | Receive (Upload.Output Review)

type Slots = (camera :: Camera.Slot, files :: Upload.Slot Review)

open
  :: forall action slots
   . (Output -> action)
  -> H.ComponentHTML action (readCoupon :: Slot | slots) AppM
open = HH.slot (Proxy @"readCoupon") unit component unit

component :: forall query input. H.Component query input Output AppM
component = H.mkComponent
  { initialState: \_ -> { link: "", isLooking: false, hasCamera: false, progress: Idle }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Open }
  }

handle :: Action -> H.HalogenM State Action Slots Output AppM Unit
handle = case _ of
  Open -> do
    Dialog.open
    hasCamera <- liftEffect Camera.canReadCodes
    H.modify_ _ { hasCamera = hasCamera }
  Leave -> leave Closed
  Type link -> H.modify_ _ { link = link, progress = Idle }
  Submit event -> do
    liftEffect (Event.preventDefault event)
    { link } <- H.get
    readLink (String.trim link)
  ToggleCamera -> H.modify_ \state -> state { isLooking = not state.isLooking }
  See (Camera.Found link) -> do
    -- The link stays there, to be opened when the tax office refuses it.
    H.modify_ _ { isLooking = false, link = link }
    readLink link
  Receive (Upload.Sent review) -> leave (Read review)
  Receive Upload.Closed -> leave Closed

readLink :: String -> H.HalogenM State Action Slots Output AppM Unit
readLink link = Progress.track (Env.attempt (Coupons.readLink link)) (leave <<< Read)

leave :: Output -> H.HalogenM State Action Slots Output AppM Unit
leave output = Dialog.close *> H.raise output

render :: State -> H.ComponentHTML Action Slots AppM
render state@{ isLooking, hasCamera } = Dialog.view
  { title: Words.title, size: Dialog.Usual, leave: Leave }
  [ HH.p [ css "upload-note" ] [ HH.text Words.note ]
  , HH.div [ css "coupon-ways" ]
      [ if hasCamera then Button.view (Button.secondary cameraLabel ToggleCamera)
        else HH.p [ css "coupon-note" ] [ HH.text Words.noCamera ]
      , whenHtml isLooking \_ -> Camera.view See
      , linkForm state
      , HH.p [ css "coupon-note" ] [ HH.text Words.fileNote ]
      ]
  , Upload.field
      { accept: FileKinds.coupon, isMultiple: false, confirm: Files.send, send: readFirst }
      Receive
  ]
  where
  cameraLabel = if isLooking then Words.closeCamera else Words.openCamera
  readFirst files = maybe (pure (Left Failure.ChangedFile)) (Env.attempt <<< Coupons.readFile) (Array.head files)

linkForm :: forall widget. State -> HH.HTML widget Action
linkForm { link, progress } = HH.form [ css "coupon-link", HE.onSubmit Submit ]
  [ HH.div [ css "coupon-link-row" ]
      [ Field.input (Field.named Link [])
          [ HP.type_ HP.InputUrl
          , HP.pattern "https?://.*"
          , Field.limited linkLimit
          , HP.value link
          , HE.onValueInput Type
          ]
      , Button.view ((Button.submitAside label) { isDisabled = isRunning })
      ]
  , maybeHtml (Progress.failureOf progress) Page.failure
  -- Only then the services know that the link is of a tax office.
  , whenHtml isRefusedByOffice \_ ->
      HH.a [ HP.href link, HP.target "_blank", HP.rel "noreferrer" ] [ HH.text Words.openLink ]
  ]
  where
  isRunning = Progress.isRunning progress
  label = if isRunning then Words.reading else Words.read
  isRefusedByOffice = (Failure.code =<< Progress.failureOf progress) == Just taxOfficeUnavailable

taxOfficeUnavailable :: String
taxOfficeUnavailable = "tax_office_unavailable"

linkLimit :: Int
linkLimit = 2000
