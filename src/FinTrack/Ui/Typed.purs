-- | Reads what a person typed in a form. Every field that is wrong is told at once.
module FinTrack.Ui.Typed
  ( Checked
  , Typed
  , account
  , amount
  , amountOrZero
  , category
  , choice
  , day
  , isPresent
  , month
  , number
  , optionalMonth
  , quantity
  , read
  , refuse
  , signedAmount
  , text
  ) where

import Prelude

import Control.Alternative (guard)
import Data.Array as Array
import Data.Int as Int
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.String as String
import Data.Validation.Semigroup (V)
import Data.Validation.Semigroup as V
import Effect (Effect)
import FinTrack.Value.Calendar (Day, Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (AccountId, CategoryId)
import FinTrack.Value.Id as Id
import FinTrack.Value.Quantity (Quantity)
import FinTrack.Value.Quantity as Quantity
import FinTrack.Words.Fields (Field)
import FinTrack.Words.Fields as Fields
import Foreign.Object (Object)
import Foreign.Object as Object
import Web.HTML.HTMLElement (HTMLElement)

-- | The texts of a form, each one with the name of its field.
newtype Typed = Typed (Object String)

-- | A value that was read, or the fields that are wrong.
type Checked = V (Array Field)

-- | Reads a form as it is now.
read :: HTMLElement -> Effect Typed
read form = Typed <$> readImpl form

text :: Field -> Typed -> String
text field (Typed texts) = String.trim (fromMaybe "" (Object.lookup (Fields.code field) texts))

-- | Whether the form had a field at all.
isPresent :: Field -> Typed -> Boolean
isPresent field (Typed texts) = Object.member (Fields.code field) texts

-- | An amount above zero.
amount :: Field -> Typed -> Checked Cents
amount field = check field \written -> do
  cents <- Cents.read written
  guard (Cents.isPositive cents)
  pure cents

-- | An amount of a field that may stay empty.
amountOrZero :: Field -> Typed -> Checked Cents
amountOrZero field = check field case _ of
  "" -> Just Cents.zero
  written -> Cents.read written

-- | An amount that may be a debt. Nothing typed is zero.
signedAmount :: Field -> Typed -> Checked Cents
signedAmount field = check field Cents.readSigned

number :: Field -> Typed -> Checked Int
number field = check field Int.fromString

quantity :: Field -> Typed -> Checked Quantity
quantity field = check field Quantity.read

day :: Field -> Typed -> Checked Day
day field = check field Calendar.readDay

month :: Field -> Typed -> Checked Month
month field = check field Calendar.readMonth

optionalMonth :: Field -> Typed -> Checked (Maybe Month)
optionalMonth field = check field case _ of
  "" -> Just Nothing
  written -> Just <$> Calendar.readMonth written

-- | One of the options of a list, by its code.
choice :: forall option. Array option -> (option -> String) -> Field -> Typed -> Checked option
choice options codeOf field = check field \code -> Array.find ((_ == code) <<< codeOf) options

category :: Field -> Typed -> CategoryId
category field = Id.fromText <<< text field

-- | The account of an item, which may have none.
account :: Field -> Typed -> Maybe AccountId
account field answers = case text field answers of
  "" -> Nothing
  id -> Just (Id.fromText id)

refuse :: forall value. Field -> Checked value
refuse = V.invalid <<< Array.singleton

check :: forall value. Field -> (String -> Maybe value) -> Typed -> Checked value
check field parse answers = maybe (refuse field) pure (parse (text field answers))

foreign import readImpl :: HTMLElement -> Effect (Object String)
