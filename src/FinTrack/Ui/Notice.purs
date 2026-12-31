-- | A window that only says something.
module FinTrack.Ui.Notice
  ( Output(..)
  , Slot
  , open
  ) where

import Prelude

import Data.Maybe (Maybe(..))
import Effect.Class (class MonadEffect)
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Dialog as Dialog
import FinTrack.Ui.Html (css)
import FinTrack.Words.Forms as Forms
import Halogen as H
import Halogen.HTML as HH
import Type.Proxy (Proxy(..))

type Notice = { title :: String, text :: String }

data Output = Closed

type Slot = forall query. H.Slot query Output Unit

data Action
  = Open
  | Leave

open
  :: forall action slots m
   . MonadEffect m
  => Notice
  -> (Output -> action)
  -> H.ComponentHTML action (notice :: Slot | slots) m
open = HH.slot (Proxy @"notice") unit component

component :: forall query m. MonadEffect m => H.Component query Notice Output m
component = H.mkComponent
  { initialState: identity
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Open }
  }

handle :: forall slots m. MonadEffect m => Action -> H.HalogenM Notice Action slots Output m Unit
handle = case _ of
  Open -> Dialog.open
  Leave -> Dialog.close *> H.raise Closed

render :: forall widget. Notice -> HH.HTML widget Action
render { title, text } = Dialog.view { title, size: Dialog.Usual, leave: Leave }
  [ HH.p_ [ HH.text text ]
  , HH.div [ css "buttons" ] [ Button.view (Button.secondary Forms.close Leave) ]
  ]
