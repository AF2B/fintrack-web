-- | A question before something that a person may regret.
module FinTrack.Ui.Confirm
  ( Output(..)
  , Question
  , Slot
  , ask
  ) where

import Prelude

import Data.Either (Either)
import Data.Maybe (Maybe(..))
import FinTrack.Env (AppM)
import FinTrack.Server.Failure (Failure)
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Dialog as Dialog
import FinTrack.Ui.Html (classes, css, maybeHtml)
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Progress (Progress(..))
import FinTrack.Ui.Progress as Progress
import FinTrack.Words.Forms as Words
import Halogen as H
import Halogen.HTML as HH
import Type.Proxy (Proxy(..))

type Question =
  { title :: String
  , text :: String -- ^ what is about to happen, and whether it can be undone
  , confirm :: String -- ^ the button that goes ahead
  , change :: AppM (Either Failure Unit)
  }

data Output
  = Closed
  | Confirmed -- ^ it happened, and the window closed

type Slot index = forall query. H.Slot query Output index

type State = { question :: Question, progress :: Progress }

data Action = Open | Leave | Accept

-- | Asks, and tells when the window closes.
ask
  :: forall action slots
   . Question
  -> (Output -> action)
  -> H.ComponentHTML action (question :: Slot Unit | slots) AppM
ask = HH.slot (Proxy @"question") unit component

component :: forall query. H.Component query Question Output AppM
component = H.mkComponent
  { initialState: \question -> { question, progress: Idle }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Open }
  }

handle :: forall slots. Action -> H.HalogenM State Action slots Output AppM Unit
handle = case _ of
  Open -> Dialog.open
  Leave -> leave Closed
  Accept -> do
    { question } <- H.get
    Progress.track question.change \_ -> leave Confirmed

leave :: forall slots. Output -> H.HalogenM State Action slots Output AppM Unit
leave output = Dialog.close *> H.raise output

render :: forall widget. State -> HH.HTML widget Action
render { question, progress } = Dialog.view
  { title: question.title, size: Dialog.Usual, leave: Leave }
  [ HH.p [ css "dialog-question" ] [ HH.text question.text ]
  , maybeHtml (Progress.failureOf progress) Page.failure
  , HH.div [ classes [ "buttons", "buttons-apart" ] ]
      [ Button.view (Button.secondary Words.cancel Leave)
      , Button.view ((Button.danger question.confirm Accept) { isDisabled = Progress.isRunning progress })
      ]
  ]
