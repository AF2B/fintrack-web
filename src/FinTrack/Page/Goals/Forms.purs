-- | The forms of goals and budgets.
module FinTrack.Page.Goals.Forms
  ( budget
  , contribution
  , goal
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), isNothing, maybe)
import FinTrack.Env as Env
import FinTrack.Server.Budgets (Budget, Usual)
import FinTrack.Server.Budgets as Budgets
import FinTrack.Server.Goals (Goal, GoalInput, Kind(..))
import FinTrack.Server.Goals as Goals
import FinTrack.Ui.Field as Field
import FinTrack.Ui.Form (Form)
import FinTrack.Ui.Form as Form
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Typed (Checked, Typed)
import FinTrack.Ui.Typed as Typed
import FinTrack.Value.Calendar (Month)
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id as Id
import FinTrack.Words.Budgets as BudgetWords
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Goals as Words

-- | Creates a goal, or changes the one that is given, as the person saw it.
goal :: Maybe Goal -> Form Void
goal existing = Form.new title fields \key typed -> save key <$> readGoal typed
  where
  title = if isNothing existing then Words.add else Words.edit
  save key input = case existing of
    Nothing -> Env.send (Goals.create key input)
    Just { id, saved } -> Env.send (Goals.update id saved input)

  fields :: Form.Fields
  fields refused =
    [ Field.text (Field.named Name refused)
        { initial: maybe "" _.name existing, limit: nameLimit }
    , Field.choice (Field.named Kind refused)
        (Goals.kindCode (maybe Reserve _.kind existing))
        (map kindOption Goals.kinds)
    , Field.amount (Field.named Target refused) (_.target <$> existing)
    , Field.amount ((Field.named Saved refused) { isRequired = false }) (_.saved <$> existing)
    , Field.amount ((Field.named Monthly refused) { isRequired = false }) (_.monthly <$> existing)
    , Field.month ((Field.named Deadline refused) { isRequired = false }) (_.deadline =<< existing)
    ]
  kindOption kind = { value: Goals.kindCode kind, label: Names.goalKind kind }

nameLimit :: Int
nameLimit = 100

readGoal :: Typed -> Checked GoalInput
readGoal typed = ado
  kind <- Typed.choice Goals.kinds Goals.kindCode Kind typed
  target <- Typed.amount Target typed
  saved <- Typed.amountOrZero Saved typed
  monthly <- Typed.amountOrZero Monthly typed
  deadline <- Typed.optionalMonth Deadline typed
  in { name: Typed.text Name typed, kind, target, saved, monthly, deadline }

-- | Adds money to a goal.
contribution :: Goal -> Form Void
contribution { id, name, monthly } = Form.new (Words.contributeTitle name) fields send
  where
  fields :: Form.Fields
  fields refused = [ Field.amount (Field.named Amount refused) (unlessZero monthly) ]

  -- The key names the contribution: trying again never counts the money twice.
  send key typed = Env.send <<< Goals.contribute id (Id.fromText (Id.toText key))
    <$> Typed.amount Amount typed

-- | Sets how much a category may take from a month.
budget :: Maybe Usual -> Month -> Budget -> Form Void
budget usual month { category, limit } =
  (Form.new (BudgetWords.setTitle category.label) fields send)
    { notes = maybe [] Array.singleton (usualNote =<< usual) <> [ BudgetWords.removeNote ] }
  where
  fields :: Form.Fields
  fields refused =
    [ Field.amount ((Field.named Limit refused) { isRequired = false }) (unlessZero limit) ]

  send _ typed = Env.send <<< Budgets.set month category.id <$> Typed.amountOrZero Limit typed

  usualNote { months, categories } = ado
    { average } <- Array.find ((_ == category.id) <<< _.category) categories
    in BudgetWords.usual (Cents.format average) months

unlessZero :: Cents -> Maybe Cents
unlessZero amount = if amount == Cents.zero then Nothing else Just amount
