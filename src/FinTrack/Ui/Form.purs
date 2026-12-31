-- | A window with a form. It sends what a person typed, shows what was refused, and
-- | closes once it is recorded.
module FinTrack.Ui.Form
  ( Extra
  , Fields
  , Form
  , Output(..)
  , Parts
  , Slot
  , formRef
  , new
  , open
  , withTyped
  ) where

import Prelude

import Data.Either (Either(..))
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Data.Validation.Semigroup as V
import Effect.Class (liftEffect)
import FinTrack.Env (AppM)
import FinTrack.Server.Failure (Failure)
import FinTrack.Ui.Button as Button
import FinTrack.Ui.CardDays as CardDays
import FinTrack.Ui.Dialog as Dialog
import FinTrack.Ui.Field (Refused)
import FinTrack.Ui.Html (css, maybeHtml)
import FinTrack.Ui.Movement as Movement
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Progress (Progress(..))
import FinTrack.Ui.Progress as Progress
import FinTrack.Ui.Typed (Checked, Typed)
import FinTrack.Ui.Typed as Typed
import FinTrack.Value.Id (RequestKey)
import FinTrack.Value.Id as Id
import FinTrack.Words.Fields as Names
import FinTrack.Words.Forms as Words
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Type.Proxy (Proxy(..))
import Web.Event.Event (Event)
import Web.Event.Event as Event

-- | The groups of fields that change while a person fills them in.
type Parts = (movement :: Movement.Slot, cardDays :: CardDays.Slot)

-- | Draws the fields, given the names of the refused ones.
type Fields = forall action. Refused -> Array (H.ComponentHTML action Parts AppM)

type Form out =
  { title :: String
  , notes :: Array String -- ^ what a person should know before typing
  , fields :: Fields
  , confirm :: String -- ^ the button that sends the form
  , send :: RequestKey -> Typed -> Checked (AppM (Either Failure Unit))
  , extras :: Array (Extra out)
  }

-- | A button that does something else with what was typed.
type Extra out = { label :: String, use :: Typed -> Checked out }

data Output out
  = Closed
  | Used out -- ^ the window stays open, for its owner to change it

type Slot out index = forall query. H.Slot query (Output out) index

type State out =
  { form :: Form out
  , key :: Maybe RequestKey -- ^ one for each window: trying again never records twice
  , invalid :: Refused
  , progress :: Progress
  }

data Action out
  = Open
  | Receive (Form out)
  | Leave
  | Submit Event
  | Use (Extra out)

-- | A form that only saves.
new
  :: forall out
   . String
  -> Fields
  -> (RequestKey -> Typed -> Checked (AppM (Either Failure Unit)))
  -> Form out
new title fields send = { title, notes: [], fields, confirm: Words.save, send, extras: [] }

-- | Opens the window of a form.
open
  :: forall out action slots
   . String -- ^ tells one window from another: a new one starts empty
  -> Form out
  -> (Output out -> action)
  -> H.ComponentHTML action (form :: Slot out String | slots) AppM
open index = HH.slot (Proxy @"form") index component

component :: forall query out. H.Component query (Form out) (Output out) AppM
component = H.mkComponent
  { initialState: \form -> { form, key: Nothing, invalid: [], progress: Idle }
  , render
  , eval: H.mkEval H.defaultEval
      { handleAction = handle, initialize = Just Open, receive = Just <<< Receive }
  }

handle :: forall out. Action out -> H.HalogenM (State out) (Action out) Parts (Output out) AppM Unit
handle = case _ of
  Open -> do
    Dialog.open
    key <- liftEffect Id.fresh
    H.modify_ _ { key = Just key }
  Receive form -> H.modify_ _ { form = form }
  Leave -> leave
  Submit event -> do
    liftEffect (Event.preventDefault event)
    { form, key } <- H.get
    for_ key \known -> withTyped (form.send known) \change ->
      Progress.track change \_ -> leave
  Use extra -> withTyped extra.use \out -> do
    H.modify_ _ { progress = Idle } -- what failed was about the form as it was
    H.raise (Used out)

leave :: forall out. H.HalogenM (State out) (Action out) Parts (Output out) AppM Unit
leave = Dialog.close *> H.raise Closed

-- | Reads what was typed in the form of `formRef`, and goes on when nothing is wrong
-- | with it. Otherwise, it keeps the names of the wrong fields.
withTyped
  :: forall value state action slots output
   . (Typed -> Checked value)
  -> (value -> H.HalogenM { invalid :: Refused | state } action slots output AppM Unit)
  -> H.HalogenM { invalid :: Refused | state } action slots output AppM Unit
withTyped check continue = do
  element <- H.getHTMLElementRef formRef
  for_ element \form -> do
    typed <- liftEffect (Typed.read form)
    case V.toEither (check typed) of
      Left wrong -> H.modify_ _ { invalid = map Names.code wrong }
      Right value -> do
        H.modify_ _ { invalid = [] }
        continue value

-- | Marks the form of a window.
formRef :: H.RefLabel
formRef = H.RefLabel "form"

render :: forall out. State out -> H.ComponentHTML (Action out) Parts AppM
render { form, invalid, progress } = Dialog.view
  { title: form.title, size: Dialog.Usual, leave: Leave }
  ( map note form.notes <>
      [ HH.form [ HP.ref formRef, css "form", HE.onSubmit Submit ]
          [ HH.div [ css "form-fields" ] (form.fields (invalid <> Progress.refusedFields progress))
          , maybeHtml (Progress.failureOf progress) Page.failure
          , HH.div [ css "buttons" ]
              ( map extraButton form.extras <>
                  [ Button.view (Button.secondary Words.cancel Leave)
                  , Button.view ((Button.submit label) { isDisabled = isRunning })
                  ]
              )
          ]
      ]
  )
  where
  isRunning = Progress.isRunning progress
  label = if isRunning then Words.saving else form.confirm
  note text = HH.p [ css "explanation" ] [ HH.text text ]
  extraButton extra = Button.view (Button.secondary extra.label (Use extra))
