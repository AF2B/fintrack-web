-- | Windows over the page. The part that draws one opens it when it starts and closes it
-- | before it leaves, so that the browser gives the focus back.
module FinTrack.Ui.Dialog
  ( Size(..)
  , close
  , focusOn
  , open
  , view
  ) where

import Prelude

import Data.Foldable (for_)
import Effect (Effect)
import Effect.Class (class MonadEffect, liftEffect)
import FinTrack.Ui.Html (classes, css, onEvent)
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Properties as HP
import Halogen.HTML.Properties.ARIA as ARIA
import Web.HTML.HTMLElement (HTMLElement)

data Size
  = Usual
  | Wide -- ^ fits a table

-- | Draws a window.
view
  :: forall widget action
   . { title :: String
     , size :: Size
     , leave :: action -- ^ the person pressed Esc
     }
  -> Array (HH.HTML widget action)
  -> HH.HTML widget action
view { title, size, leave } content = HH.dialog
  [ HP.ref window
  , HP.tabIndex (-1) -- takes the focus of a line that leaves
  , classes [ "dialog", sizeClass size ]
  , ARIA.label title
  , onEvent "cancel" (const leave)
  ]
  ([ HH.h2 [ css "dialog-title" ] [ HH.text title ] ] <> content)

sizeClass :: Size -> String
sizeClass = case _ of
  Usual -> "dialog-usual"
  Wide -> "dialog-wide"

window :: H.RefLabel
window = H.RefLabel "dialog"

-- | Shows the window. Only then the keyboard stays inside, and the page behind is out of
-- | reach.
open :: forall state action slots output m. MonadEffect m => H.HalogenM state action slots output m Unit
open = do
  element <- H.getHTMLElementRef window
  for_ element (liftEffect <<< openImpl)

-- | Closes the window, and gives the focus back to what opened it. When that is gone, as
-- | the line of something deleted, the panel around it takes the focus.
close :: forall state action slots output m. MonadEffect m => H.HalogenM state action slots output m Unit
close = do
  element <- H.getHTMLElementRef window
  for_ element (liftEffect <<< closeImpl)

-- | Moves the focus to an element, by its identifier.
focusOn :: String -> Effect Unit
focusOn = focusOnImpl

foreign import openImpl :: HTMLElement -> Effect Unit
foreign import closeImpl :: HTMLElement -> Effect Unit
foreign import focusOnImpl :: String -> Effect Unit
