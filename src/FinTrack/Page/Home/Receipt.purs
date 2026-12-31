-- | Attaches the file that proves an entry.
module FinTrack.Page.Home.Receipt
  ( Output(..)
  , Slot
  , link
  , open
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import FinTrack.Env (AppM)
import FinTrack.Env as Env
import FinTrack.Server.Entries (Transaction)
import FinTrack.Server.Failure (Failure(..))
import FinTrack.Server.Receipts as Receipts
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Confirm as Confirm
import FinTrack.Ui.Dialog as Dialog
import FinTrack.Ui.FileKinds as FileKinds
import FinTrack.Ui.Html (css, whenHtml)
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Upload as Upload
import FinTrack.Words.Files as Files
import FinTrack.Words.Receipts as Words
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Properties as HP
import Halogen.HTML.Properties.ARIA as ARIA
import Type.Proxy (Proxy(..))

data Output = Closed

type Slot = forall query. H.Slot query Output Unit

type State = { entry :: Transaction, isAsking :: Boolean }

data Action
  = Open
  | Ask
  | Answer Confirm.Output
  | Leave

type Slots = (files :: Upload.Slot Unit, question :: Confirm.Slot Unit)

open
  :: forall action slots
   . Transaction
  -> (Output -> action)
  -> H.ComponentHTML action (receipt :: Slot | slots) AppM
open = HH.slot (Proxy @"receipt") unit component

-- | Shows the file in another tab.
link :: forall widget action. Transaction -> HH.HTML widget action
link entry = HH.a
  [ HP.href (Receipts.address entry.id)
  , HP.target "_blank"
  , HP.rel "noreferrer"
  , ARIA.label (Words.viewOf (Names.entry entry))
  ]
  [ HH.text Words.view ]

component :: forall query. H.Component query Transaction Output AppM
component = H.mkComponent
  { initialState: \entry -> { entry, isAsking: false }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Open }
  }

handle :: Action -> H.HalogenM State Action Slots Output AppM Unit
handle = case _ of
  Open -> Dialog.open
  Ask -> H.modify_ _ { isAsking = true }
  Answer Confirm.Closed -> H.modify_ _ { isAsking = false }
  Answer Confirm.Confirmed -> handle Leave
  Leave -> Dialog.close *> H.raise Closed

render :: State -> H.ComponentHTML Action Slots AppM
render { entry, isAsking } = Dialog.view
  { title: Words.title, size: Dialog.Usual, leave: Leave }
  [ HH.p [ css "upload-note" ] [ HH.text (Words.note entry.description) ]
  , whenHtml entry.hasReceipt \_ -> HH.div [ css "receipt" ]
      [ link entry
      , Button.view (Button.quiet Words.remove Ask)
      , HH.p_ [ HH.text Words.replace ]
      ]
  , Upload.field
      { accept: FileKinds.receipt, isMultiple: false, confirm: Files.send, send: saveFirst }
      (const Leave)
  , whenHtml isAsking \_ -> Confirm.ask question Answer
  ]
  where
  saveFirst files =
    maybe (pure (Left ChangedFile)) (Env.send <<< Receipts.save entry.id) (Array.head files)
  question =
    { title: Words.title
    , text: Words.removeQuestion
    , confirm: Words.remove
    , change: Env.send (Receipts.remove entry.id)
    }
