-- | The address of the browser. Going to another page does not load the site again.
module FinTrack.Navigation
  ( follow
  , link
  , moves
  , returns
  , setTitle
  , whereNow
  ) where

import Prelude

import Control.Alt ((<|>))
import DOM.HTML.Indexed (HTMLa)
import Data.Array as Array
import Effect (Effect)
import FinTrack.Route (Page)
import FinTrack.Route as Route
import Halogen.HTML as HH
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Halogen.Subscription (Emitter)
import Halogen.Subscription as Subscription
import Web.Event.Event (EventType(..))
import Web.Event.Event as Event
import Web.Event.EventTarget (addEventListener, eventListener, removeEventListener)
import Web.HTML (window)
import Web.HTML.HTMLDocument as Document
import Web.HTML.Location as Location
import Web.HTML.Window as Window
import Web.UIEvent.MouseEvent (MouseEvent)
import Web.UIEvent.MouseEvent as MouseEvent

-- | The path that the browser shows.
whereNow :: Effect String
whereNow = Location.pathname =<< Window.location =<< window

-- | Tells every path that the browser goes to: by a link, and back or forward.
moves :: Emitter String
moves = whenever (EventType "popstate") whereNow

-- | Tells when a person comes back to the site: what is on the screen may be old.
returns :: Emitter Unit
returns = whenever (EventType "visibilitychange") (pure unit) <|> whenever (EventType "online") (pure unit)

-- | Runs an effect every time that something happens to the window.
whenever :: forall value. EventType -> Effect value -> Emitter value
whenever event effect = Subscription.makeEmitter \tell -> do
  target <- Window.toEventTarget <$> window
  listener <- eventListener \_ -> tell =<< effect
  addEventListener event listener false target
  pure (removeEventListener event listener false target)

-- | Draws a link to a page.
link
  :: forall widget action
   . (Page -> MouseEvent -> action) -- ^ usually ends in `follow`
  -> Page
  -> Array (HP.IProp HTMLa action)
  -> Array (HH.HTML widget action)
  -> HH.HTML widget action
link goTo page properties =
  HH.a ([ HP.href (Route.path page), HE.onClick (goTo page) ] <> properties)

-- | Goes to the page of a link. A click that opens another tab is left to the browser.
follow :: Page -> MouseEvent -> Effect Unit
follow page event = when isPlain do
  Event.preventDefault (MouseEvent.toEvent event)
  go (Route.path page)
  where
  isPlain = MouseEvent.button event == mainButton && not (Array.any (_ $ event) modifiers)
  modifiers =
    [ MouseEvent.ctrlKey, MouseEvent.metaKey, MouseEvent.shiftKey, MouseEvent.altKey ]
  mainButton = 0

setTitle :: String -> Effect Unit
setTitle title = Document.setTitle title =<< Window.document =<< window

-- | Shows another path, from its start.
foreign import go :: String -> Effect Unit
