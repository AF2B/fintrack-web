-- | The form of an entry. One that exists can also be the start of a new one, or of one
-- | that repeats.
module FinTrack.Page.Home.EntryForm
  ( Origin(..)
  , Use(..)
  , form
  ) where

import Prelude

import Data.Either (Either)
import Data.Foldable (for_)
import Data.Maybe (Maybe(..), isNothing)
import FinTrack.Delivery as Delivery
import FinTrack.Env (AppM)
import FinTrack.Env as Env
import FinTrack.Server.Categories (Category)
import FinTrack.Outbox (Waiting)
import FinTrack.Server.Entries (Entry, Movement, Transaction)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Failure (Failure)
import FinTrack.Ui.Field as Field
import FinTrack.Ui.Form (Extra, Form)
import FinTrack.Ui.Form as Form
import FinTrack.Ui.Movement as Movement
import FinTrack.Ui.Typed (Checked, Typed)
import FinTrack.Ui.Typed as Typed
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Id (RequestKey)
import FinTrack.Words.Commitments as Commitments
import FinTrack.Words.Entries as Words
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Offline as Offline
import Record as Record

data Origin
  = Blank Day -- ^ a new one, which starts on this day
  | Existing Transaction
  | Copied Transaction
  | Kept Waiting -- ^ one that is only in this browser

-- | What else a person can do with the values of an entry.
data Use
  = Copy Transaction
  | Repeat Transaction Entry -- ^ the entry, and what was typed over it

form :: Array Category -> Origin -> Form Use
form categories origin =
  (Form.new title fields send) { notes = notes, extras = extras }
  where
  { title, notes, initial, date, extras } = startOf origin

  fields :: Form.Fields
  fields refused =
    [ Movement.draw
        { initial
        , categories
        , amountLabel: Fields.label Amount
        , moment: [ Field.day (Field.named Date refused) date ]
        , refused
        }
    ]

  send key typed = save origin key <$> read typed

type Start =
  { title :: String
  , notes :: Array String
  , initial :: Maybe Movement
  , date :: Day
  , extras :: Array (Extra Use)
  }

startOf :: Origin -> Start
startOf = case _ of
  Blank date -> { title: Words.add, notes: [], initial: Nothing, date, extras: [] }
  Existing entry ->
    { title: Words.edit
    , notes: []
    , initial: Just (Entries.movementOf entry)
    , date: entry.date
    , extras: usesOf entry
    }
  Copied entry ->
    { title: Words.add
    , notes: [ Words.copyNote ]
    , initial: Just (Entries.movementOf entry)
    , date: entry.date
    , extras: []
    }
  Kept { entry } ->
    { title: Offline.edit
    , notes: []
    , initial: Just (Entries.movementOf entry)
    , date: entry.date
    , extras: []
    }

-- | An installment has its own way of repeating.
usesOf :: Transaction -> Array (Extra Use)
usesOf entry = [ copy ] <> if isNothing entry.installment then [ repeat ] else []
  where
  copy = { label: Words.copy, use: \_ -> pure (Copy entry) }
  repeat = { label: Commitments.repeat, use: map (Repeat entry) <<< read }

read :: Typed -> Checked Entry
read typed = ado
  movement <- Movement.read typed
  date <- Typed.day Date typed
  in Record.merge movement { date }

-- | Records the entry, and shows the month where it went.
save :: Origin -> RequestKey -> Entry -> AppM (Either Failure Unit)
save origin key entry = case origin of
  Blank _ -> Delivery.record { key, entry }
  Copied _ -> Delivery.record { key, entry }
  -- The key that it already has: it may have arrived before the network failed.
  Kept waiting -> Delivery.record waiting { entry = entry }
  Existing { id } -> do
    result <- Env.send (Entries.update id entry)
    for_ result \_ -> Env.chooseMonth (Calendar.monthOf entry.date)
    pure result
