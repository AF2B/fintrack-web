-- | Small pieces of HTML that every part of the screen uses.
module FinTrack.Ui.Html
  ( Plain
  , classes
  , css
  , detail
  , maybeHtml
  , onEvent
  , style
  , whenHtml
  ) where

import Prelude

import Data.Maybe (Maybe, maybe)
import Halogen.HTML as HH
import Halogen.HTML.Core as Core
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Web.Event.Event (Event, EventType(..))

-- | HTML that does nothing by itself.
type Plain = HH.PlainHTML

css :: forall row action. String -> HP.IProp (class :: String | row) action
css name = HP.class_ (HH.ClassName name)

classes :: forall row action. Array String -> HP.IProp (class :: String | row) action
classes names = HP.classes (map HH.ClassName names)

-- | A second line of a cell.
detail :: forall widget action. Array (HH.HTML widget action) -> HH.HTML widget action
detail = HH.span [ css "table-detail" ]

maybeHtml :: forall value widget action. Maybe value -> (value -> HH.HTML widget action) -> HH.HTML widget action
maybeHtml value draw = maybe (HH.text "") draw value

whenHtml :: forall widget action. Boolean -> (Unit -> HH.HTML widget action) -> HH.HTML widget action
whenHtml condition draw = if condition then draw unit else HH.text ""

-- | Sizes and places that are only known now. They go through the object of the element:
-- | the security policy of the site refuses the attribute.
style :: forall row action. String -> HP.IProp row action
style = HP.prop (Core.PropName "style")

-- | An event that the library has no name for.
onEvent :: forall row action. String -> (Event -> action) -> HP.IProp row action
onEvent name = HE.handler (EventType name)
