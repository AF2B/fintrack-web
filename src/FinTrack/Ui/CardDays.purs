-- | The days of a credit card, which only an account that is one has.
module FinTrack.Ui.CardDays
  ( Slot
  , draw
  , read
  ) where

import Prelude

import Data.Maybe (Maybe(..), isJust)
import FinTrack.Env (AppM)
import FinTrack.Server.Accounts (Card)
import FinTrack.Ui.Field (Refused)
import FinTrack.Ui.Field as Field
import FinTrack.Ui.Typed (Checked, Typed)
import FinTrack.Ui.Typed as Typed
import FinTrack.Ui.Html (css)
import FinTrack.Words.Accounts as Words
import FinTrack.Words.Fields (Field(..))
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Type.Proxy (Proxy(..))

type Input = { initial :: Maybe Card, refused :: Refused }

type Slot = forall query. H.Slot query Void Unit

type State = { input :: Input, isCard :: Boolean }

data Action
  = Receive Input
  | Mark Boolean

-- | Draws the days, once a person says that the account is a card.
draw :: forall action slots. Input -> H.ComponentHTML action (cardDays :: Slot | slots) AppM
draw = HH.slot_ (Proxy @"cardDays") unit component

-- | Reads the days, when the form has them.
read :: Typed -> Checked (Maybe Card)
read typed
  | Typed.isPresent ClosingDay typed = ado
      closingDay <- Typed.number ClosingDay typed
      dueDay <- Typed.number DueDay typed
      in Just { closingDay, dueDay }
  | otherwise = pure Nothing

component :: forall query. H.Component query Input Void AppM
component = H.mkComponent
  { initialState: \input -> { input, isCard: isJust input.initial }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, receive = Just <<< Receive }
  }

handle :: Action -> H.HalogenM State Action () Void AppM Unit
handle = case _ of
  Receive input -> H.modify_ _ { input = input }
  Mark isCard -> H.modify_ _ { isCard = isCard }

render :: forall widget. State -> HH.HTML widget Action
render { input: { initial, refused }, isCard } = HH.div [ css "joined" ]
  ( [ HH.label_
        [ HH.input [ HP.type_ HP.InputCheckbox, HP.checked isCard, HE.onChecked Mark ]
        , HH.text (" " <> Words.isCard)
        ]
    ] <> if isCard then [ dayField ClosingDay _.closingDay, dayField DueDay _.dueDay ] else []
  )
  where
  dayField field dayOf = Field.number (Field.named field refused)
    { initial: dayOf <$> initial, min: 1, max: 31 }
