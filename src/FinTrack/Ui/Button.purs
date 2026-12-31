-- | Buttons of the design system.
module FinTrack.Ui.Button
  ( Button
  , Kind
  , danger
  , primary
  , quiet
  , quietAbout
  , secondary
  , submit
  , submitAside
  , view
  ) where

import Prelude

import Data.Maybe (Maybe(..))
import FinTrack.Ui.Html (classes)
import Halogen.HTML as HH
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Halogen.HTML.Properties.ARIA as ARIA

data Kind = Primary | Secondary | Danger | Quiet

type Button action =
  { kind :: Kind
  , label :: String
  , accessible :: String -- ^ what a screen reader says, when the label needs its surroundings
  , isDisabled :: Boolean
  , press :: Maybe action -- ^ nothing when the button submits its form
  }

-- | What a person most likely came to do.
primary :: forall action. String -> action -> Button action
primary = ofKind Primary

secondary :: forall action. String -> action -> Button action
secondary = ofKind Secondary

-- | Something that loses data.
danger :: forall action. String -> action -> Button action
danger = ofKind Danger

-- | An action beside a value, such as the ones of a line of a table.
quiet :: forall action. String -> action -> Button action
quiet = ofKind Quiet

-- | A quiet button that says what it is about to who does not see the line.
quietAbout :: forall action. String -> String -> action -> Button action
quietAbout subject label press = (quiet label press) { accessible = label <> " " <> subject }

-- | Sends the form around it.
submit :: forall action. String -> Button action
submit label = { kind: Primary, label, accessible: label, isDisabled: false, press: Nothing }

-- | Sends a form that is not the main thing of its window.
submitAside :: forall action. String -> Button action
submitAside label = (submit label) { kind = Secondary }

ofKind :: forall action. Kind -> String -> action -> Button action
ofKind kind label press =
  { kind, label, accessible: label, isDisabled: false, press: Just press }

view :: forall widget action. Button action -> HH.HTML widget action
view { kind, label, accessible, isDisabled, press } = HH.button
  ( [ classes ([ "button" ] <> kindClass kind), HP.disabled isDisabled ]
      <> (if accessible == label then [] else [ ARIA.label accessible ])
      <> case press of
        Just action -> [ HP.type_ HP.ButtonButton, HE.onClick (const action) ]
        Nothing -> [ HP.type_ HP.ButtonSubmit ]
  )
  [ HH.text label ]

kindClass :: Kind -> Array String
kindClass = case _ of
  Primary -> [ "button-primary" ]
  Secondary -> []
  Danger -> [ "button-danger" ]
  Quiet -> [ "button-quiet" ]
