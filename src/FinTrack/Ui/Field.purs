-- | Fields of a form: a label, a control, and what is wrong with the value.
-- |
-- | The browser keeps what a person types: drawing a field again never changes it, and
-- | the values are read when the form is sent.
module FinTrack.Ui.Field
  ( Choice
  , Refused
  , Settings
  , account
  , amount
  , choice
  , day
  , identifier
  , input
  , limited
  , month
  , named
  , number
  , select
  , starting
  , text
  ) where

import Prelude

import DOM.HTML.Indexed (HTMLinput, HTMLselect)
import Data.Array (elem)
import Data.Maybe (Maybe(..), fromMaybe, isJust)
import FinTrack.Server.Accounts (Account)
import FinTrack.Ui.Html (css, maybeHtml)
import FinTrack.Ui.Names as Names
import FinTrack.Value.Calendar (Day, Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (AccountId)
import FinTrack.Value.Id as Id
import FinTrack.Words.Accounts as Accounts
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Forms as Forms
import Halogen.HTML as HH
import Halogen.HTML.Properties as HP
import Halogen.HTML.Properties.ARIA as ARIA

-- | The names of the fields that were refused, here or by the services.
type Refused = Array String

type Settings =
  { field :: Field
  , label :: String
  , note :: Maybe String -- ^ more about the value; a problem takes its place
  , isRequired :: Boolean
  , refused :: Refused
  }

type Choice = { value :: String, label :: String }

-- | A field that has to be filled in, with its usual label.
named :: Field -> Refused -> Settings
named field refused = { field, label: Fields.label field, note: Nothing, isRequired: true, refused }

-- | The identifier of the control of a field.
identifier :: Field -> String
identifier field = "field-" <> Fields.code field

text :: forall widget action. Settings -> { initial :: String, limit :: Int } -> HH.HTML widget action
text settings { initial, limit } = input settings [ limited limit, starting initial ]

amount :: forall widget action. Settings -> Maybe Cents -> HH.HTML widget action
amount settings initial = input settings
  [ HP.attr (HH.AttrName "inputmode") "decimal"
  , HP.attr (HH.AttrName "autocomplete") "off"
  , HP.placeholder Forms.amountHint
  , starting (maybeText Cents.write initial)
  ]

number
  :: forall widget action
   . Settings
  -> { initial :: Maybe Int, min :: Int, max :: Int }
  -> HH.HTML widget action
number settings { initial, min, max } = input settings
  [ HP.type_ HP.InputNumber
  , HP.attr (HH.AttrName "min") (show min)
  , HP.attr (HH.AttrName "max") (show max)
  , starting (maybeText show initial)
  ]

day :: forall widget action. Settings -> Day -> HH.HTML widget action
day settings initial =
  input settings [ HP.type_ HP.InputDate, starting (Calendar.dayText initial) ]

-- | A month of a year. A browser without a field for it shows a text one, with a hint.
month :: forall widget action. Settings -> Maybe Month -> HH.HTML widget action
month settings initial = input settings
  [ HP.type_ HP.InputMonth
  , HP.pattern "\\d{4}-(0[1-9]|1[0-2])"
  , HP.placeholder Forms.monthHint
  , starting (maybeText Calendar.monthText initial)
  ]

-- | A choice among options, that starts in one of them.
choice :: forall widget action. Settings -> String -> Array Choice -> HH.HTML widget action
choice settings initial = select settings initial []

-- | The account of an item. Who has none never sees the field, and saving before the
-- | accounts arrive does not take the item out of its own.
account
  :: forall widget action
   . Refused
  -> Array Account
  -> Maybe AccountId
  -> HH.HTML widget action
account refused accounts initial = case Names.selectableAccounts initial accounts of
  [] -> HH.input
    [ HP.type_ HP.InputHidden, HP.name (Fields.code Account), starting (maybeText Id.toText initial) ]
  options -> choice (named Account refused) (maybeText Id.toText initial)
    ([ { value: "", label: Accounts.none } ] <> map option options)
  where
  option known = { value: Id.toText known.id, label: Names.option known known.name }

-- | A field with any other control that receives a text.
input :: forall widget action. Settings -> Array (HP.IProp HTMLinput action) -> HH.HTML widget action
input settings properties = frame settings $ HH.input
  ( [ HP.id (identifier settings.field)
    , HP.name (Fields.code settings.field)
    , HP.required settings.isRequired
    ] <> described settings <> properties
  )

select
  :: forall widget action
   . Settings
  -> String -- ^ value of the chosen option
  -> Array (HP.IProp HTMLselect action)
  -> Array Choice
  -> HH.HTML widget action
select settings chosen properties options = frame settings $ HH.select
  ( [ HP.id (identifier settings.field), HP.name (Fields.code settings.field) ]
      <> described settings
      <> properties
  )
  (map option options)
  where
  option { value, label } = HH.option [ HP.value value, HP.selected (value == chosen) ] [ HH.text label ]

-- | What a field has when the form opens. It is an attribute, because the property would
-- | undo what a person typed.
starting :: forall row action. String -> HP.IProp row action
starting = HP.attr (HH.AttrName "value")

-- | The most characters that a field accepts.
limited :: forall row action. Int -> HP.IProp row action
limited = HP.attr (HH.AttrName "maxlength") <<< show

frame :: forall widget action. Settings -> HH.HTML widget action -> HH.HTML widget action
frame settings@{ field, label } control = HH.div [ css "form-field" ]
  [ HH.label [ HP.for (identifier field) ] [ HH.text label ]
  , control
  , maybeHtml (explanation settings) \shown -> HH.span
      [ HP.id (noteId field), css (if isRefused settings then "form-problem" else "form-note") ]
      [ HH.text shown ]
  ]

described :: forall row action. Settings -> Array (HP.IProp row action)
described settings = [ ARIA.invalid (show (isRefused settings)) ]
  <> if isJust (explanation settings) then [ ARIA.describedBy (noteId settings.field) ] else []

noteId :: Field -> String
noteId field = identifier field <> "-note"

explanation :: Settings -> Maybe String
explanation settings
  | isRefused settings = Just (Fields.problem settings.field)
  | otherwise = settings.note

isRefused :: Settings -> Boolean
isRefused { field, refused } = Fields.code field `elem` refused

maybeText :: forall value. (value -> String) -> Maybe value -> String
maybeText write = fromMaybe "" <<< map write
