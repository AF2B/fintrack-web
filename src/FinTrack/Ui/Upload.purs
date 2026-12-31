-- | Sends files, and lists what must be fixed in them.
module FinTrack.Ui.Upload
  ( Files
  , Output(..)
  , Slot
  , Upload
  , field
  , window
  ) where

import Prelude

import Data.Array (null)
import Data.Either (Either)
import Data.Maybe (Maybe(..))
import Effect (Effect)
import Effect.Class (liftEffect)
import FinTrack.Env (AppM)
import FinTrack.Server.Failure (Failure)
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Dialog as Dialog
import FinTrack.Ui.Html (classes, css, maybeHtml, onEvent)
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Progress (Progress(..))
import FinTrack.Ui.Progress as Progress
import FinTrack.Words.Files as Words
import FinTrack.Words.Forms as Forms
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Type.Proxy (Proxy(..))
import Web.Event.Event (Event)
import Web.File.File (File)

-- | A field that receives files, with the button that sends them.
type Files out =
  { accept :: String -- ^ kinds of file
  , isMultiple :: Boolean
  , confirm :: String
  , send :: Array File -> AppM (Either Failure out)
  }

-- | A window that only sends files.
type Upload out =
  { title :: String
  , note :: String -- ^ what happens to the data that is already there
  , files :: Files out
  }

data Output out
  = Closed
  | Sent out

type Slot out = forall query. H.Slot query (Output out) Unit

type State out = { files :: Files out, chosen :: Array File, progress :: Progress }

data Action
  = Leave
  | Empty Event
  | Choose Event
  | Send

-- | Draws the field, for a window that has more than it.
field
  :: forall out action slots
   . Files out
  -> (Output out -> action)
  -> H.ComponentHTML action (files :: Slot out | slots) AppM
field = HH.slot (Proxy @"files") unit fieldComponent

fieldComponent :: forall query out. H.Component query (Files out) (Output out) AppM
fieldComponent = H.mkComponent
  { initialState: \files -> { files, chosen: [], progress: Idle }
  , render: renderField
  , eval: H.mkEval H.defaultEval { handleAction = handle }
  }

handle :: forall out. Action -> H.HalogenM (State out) Action () (Output out) AppM Unit
handle = case _ of
  Leave -> H.raise Closed
  Empty event -> do
    liftEffect (emptyImpl event)
    H.modify_ _ { chosen = [] }
  Choose event -> do
    chosen <- liftEffect (chosenImpl event)
    H.modify_ _ { chosen = chosen, progress = Idle }
  Send -> do
    { files, chosen } <- H.get
    Progress.track (files.send chosen) (H.raise <<< Sent)

renderField :: forall out widget. State out -> HH.HTML widget Action
renderField { files, chosen, progress } = HH.div [ css "joined" ]
  [ HH.label [ HP.for inputId, css "upload-label" ] [ HH.text Words.file ]
  , HH.input
      [ HP.id inputId
      , HP.type_ HP.InputFile
      , HP.attr (HH.AttrName "accept") files.accept
      , HP.multiple files.isMultiple
      , css "upload-input"
      , onEvent "click" Empty -- the same file, now corrected, only counts as a change after an empty field
      , HE.onChange Choose
      ]
  , maybeHtml (Progress.failureOf progress) Page.failure
  , HH.div [ classes [ "buttons", "buttons-apart" ] ]
      [ Button.view (Button.secondary Forms.cancel Leave)
      , Button.view ((Button.primary label Send) { isDisabled = null chosen || isRunning })
      ]
  ]
  where
  isRunning = Progress.isRunning progress
  label = if isRunning then Words.sending else files.confirm

inputId :: String
inputId = "upload"

type WindowSlots out = (files :: Slot out)

data WindowAction out
  = Open
  | Finish (Output out)

-- | Opens a window that sends files.
window
  :: forall out action slots
   . Upload out
  -> (Output out -> action)
  -> H.ComponentHTML action (upload :: Slot out | slots) AppM
window = HH.slot (Proxy @"upload") unit windowComponent

windowComponent :: forall query out. H.Component query (Upload out) (Output out) AppM
windowComponent = H.mkComponent
  { initialState: identity
  , render: renderWindow
  , eval: H.mkEval H.defaultEval { handleAction = handleWindow, initialize = Just Open }
  }

handleWindow
  :: forall out
   . WindowAction out
  -> H.HalogenM (Upload out) (WindowAction out) (WindowSlots out) (Output out) AppM Unit
handleWindow = case _ of
  Open -> Dialog.open
  Finish output -> Dialog.close *> H.raise output

renderWindow :: forall out. Upload out -> H.ComponentHTML (WindowAction out) (WindowSlots out) AppM
renderWindow { title, note, files } = Dialog.view
  { title, size: Dialog.Usual, leave: Finish Closed }
  [ HH.p [ css "upload-note" ] [ HH.text note ]
  , field files Finish
  ]

foreign import chosenImpl :: Event -> Effect (Array File)
foreign import emptyImpl :: Event -> Effect Unit
