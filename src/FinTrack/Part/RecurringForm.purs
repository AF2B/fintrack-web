-- | The form of an entry that repeats every month.
module FinTrack.Part.RecurringForm
  ( Origin(..)
  , form
  ) where

import Prelude

import Data.Maybe (Maybe(..))
import FinTrack.Env as Env
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Entries (Movement)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Http (Request)
import FinTrack.Server.Recurring (Recurring, RecurringInput)
import FinTrack.Server.Recurring as Recurring
import FinTrack.Ui.Field as Field
import FinTrack.Ui.Form (Form)
import FinTrack.Ui.Form as Form
import FinTrack.Ui.Movement as Movement
import FinTrack.Ui.Typed (Checked, Typed)
import FinTrack.Ui.Typed as Typed
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Id (EntryId)
import FinTrack.Words.Commitments as Words
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import Record as Record

-- | What the form is about.
data Origin
  = Blank
  | Existing Recurring
  | Repeating { entry :: EntryId, movement :: Movement, date :: Day } -- ^ the entry stays as the one of its month

form :: forall out. Array Category -> Origin -> Form out
form categories origin = (Form.new title fields send) { notes = notes }
  where
  { title, notes, initial, day } = startOf origin

  fields :: Form.Fields
  fields refused =
    [ Movement.draw
        { initial
        , categories
        , amountLabel: Fields.label Amount
        , moment: [ Field.number (Field.named DayOfMonth refused) { initial: Just day, min: 1, max: 31 } ]
        , refused
        }
    ]
  send _ typed = Env.send <<< save origin <$> read typed

startOf
  :: Origin
  -> { title :: String, notes :: Array String, initial :: Maybe Movement, day :: Int }
startOf = case _ of
  Blank -> { title: Words.addRecurring, notes: [], initial: Nothing, day: 1 }
  Existing recurring ->
    { title: Words.editRecurring
    , notes: []
    , initial: Just (Entries.movementOf recurring)
    , day: recurring.day
    }
  Repeating { movement, date } ->
    { title: Words.addRecurring
    , notes: [ Words.repeatNote ]
    , initial: Just movement
    , day: Calendar.dayOfMonth date
    }

read :: Typed -> Checked RecurringInput
read typed = ado
  movement <- Movement.read typed
  day <- Typed.number DayOfMonth typed
  in Record.merge movement { day }

save :: Origin -> RecurringInput -> Request Unit
save = case _ of
  Blank -> Recurring.create Nothing
  Existing { id } -> Recurring.update id
  Repeating { entry } -> Recurring.create (Just entry)
