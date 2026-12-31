-- | The forms of the decisions that a person can try out. Nothing is sent anywhere: a
-- | decision only joins the ones that are already there.
module FinTrack.Page.Simulation.Forms
  ( everyMonth
  , living
  , purchase
  , recurring
  , settlement
  ) where

import Prelude

import Control.Monad.Reader (asks)
import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import Data.Tuple (Tuple(..), uncurry)
import Data.Validation.Semigroup (andThen)
import Effect.Class (liftEffect)
import FinTrack.Decisions (Decisions)
import FinTrack.Decisions as Decisions
import FinTrack.Env (AppM)
import FinTrack.Server.Accounts (Account)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Failure (Failure)
import FinTrack.Server.Plans (Plan)
import FinTrack.Server.Recurring (Recurring)
import FinTrack.Server.Shared as Shared
import FinTrack.Server.Simulation (Change(..), Monthly)
import FinTrack.Ui.Field (Refused)
import FinTrack.Ui.Field as Field
import FinTrack.Ui.Form (Form)
import FinTrack.Ui.Form as Form
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Typed (Checked, Typed)
import FinTrack.Ui.Typed as Typed
import FinTrack.Value.Calendar (Day, Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id as Id
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Simulation as Words
import Halogen.HTML as HH
import Halogen.HTML.Properties as HP

-- | Something new, bought at once or in installments.
purchase :: Array Account -> Day -> Form Void
purchase accounts today = changeForm Words.buy fields \typed -> ado
  amount <- Typed.amount Amount typed
  installments <- Typed.number Installments typed
  date <- Typed.day Date typed
  in
    Tuple (Typed.text Description typed)
      (Buying { amount, installments, date, account: Typed.account Account typed })
  where
  fields :: Form.Fields
  fields refused =
    [ labelField refused
    , Field.amount (Field.named Amount refused) Nothing
    , Field.number ((Field.named Installments refused) { note = Just Words.installmentsNote })
        { initial: Just 1, min: 1, max: mostInstallments }
    , Field.input (Field.named Date refused)
        [ HP.type_ HP.InputDate
        , HP.attr (HH.AttrName "min") (Calendar.dayText today)
        , Field.starting (Calendar.dayText today)
        ]
    , Field.account refused accounts Nothing
    ]

mostInstallments :: Int
mostInstallments = 120

-- | Money that would come in or go out every month.
everyMonth :: Month -> Form Void
everyMonth current = changeForm Words.everyMonth fields \typed ->
  Tuple (Typed.text Description typed) <<< EveryMonth <$> readMonthly current typed
  where
  fields :: Form.Fields
  fields refused =
    [ labelField refused
    , Field.choice (Field.named Direction refused) (maybe "" _.value (Array.head directions)) directions
    , Field.amount (Field.named Amount refused) Nothing
    , Field.month (Field.named FirstMonth refused) (Just current)
    , Field.month
        ((Field.named LastMonth refused) { isRequired = false, note = Just Words.endsNote })
        Nothing
    ]
  directions = map direction Entries.directions
  direction code = { value: Entries.directionCode code, label: Names.direction code }

readMonthly :: Month -> Typed -> Checked Monthly
readMonthly current typed = values `andThen` inOrder
  where
  values = ado
    amount <- Typed.amount Amount typed
    direction <- Typed.choice Entries.directions Entries.directionCode Direction typed
    from <- Typed.month FirstMonth typed
    until <- Typed.optionalMonth LastMonth typed
    in { amount, direction, from, until }
  inOrder monthly
    | monthly.from < current = Typed.refuse FirstMonth
    | maybe false (_ < monthly.from) monthly.until = Typed.refuse LastMonth
    | otherwise = pure monthly

-- | Another amount for an entry that repeats, or its end.
recurring :: Month -> Array Recurring -> Form Void
recurring current known = changeForm Words.changeRecurring fields \typed -> ado
  { id, description } <- Typed.choice known (Id.toText <<< _.id) Recurring typed
  amount <- Typed.amountOrZero Amount typed
  from <- Typed.month FirstMonth typed
  in Tuple description (ChangingRecurring { id, amount, from })
  where
  fields :: Form.Fields
  fields refused =
    [ Field.choice (Field.named Recurring refused) "" (map option known)
    , Field.amount
        ( (Field.named Amount refused)
            { label = Words.newAmount, note = Just Words.endNote, isRequired = false }
        )
        Nothing
    , Field.month (Field.named FirstMonth refused) (Just current)
    ]
  option { id, description, amount } =
    { value: Id.toText id, label: description <> " · " <> Cents.format amount }

-- | Paying today what is left of a purchase in installments.
settlement :: Array Plan -> Form Void
settlement plans = changeForm Words.settle fields \typed -> ado
  { id, description } <- Typed.choice plans (Id.toText <<< _.id) Plan typed
  amount <- Typed.amount Amount typed
  in Tuple description (Settling { plan: id, amount })
  where
  fields :: Form.Fields
  fields refused =
    [ Field.choice (Field.named Plan refused) "" (map option plans)
    , Field.amount
        ( (Field.named Amount refused)
            { label = Words.settlementAmount, note = Just Words.settlementNote }
        )
        Nothing
    ]
  option { id, description, remaining } =
    { value: Id.toText id, label: Words.planOption description (Cents.format remaining) }

-- | How much a person spends in a month besides what already repeats.
living :: Cents -> Form Void
living amount = decisionForm Words.livingTitle fields \typed -> ado
  written <- Typed.amountOrZero Amount typed
  in _ { living = if Typed.text Amount typed == "" then Nothing else Just written }
  where
  fields :: Form.Fields
  fields refused =
    [ Field.amount
        ((Field.named Amount refused) { isRequired = false, note = Just Words.livingNote })
        (Just amount)
    ]

-- | A form that adds a decision, with the name that the person sees.
changeForm :: String -> Form.Fields -> (Typed -> Checked (Tuple String Change)) -> Form Void
changeForm title fields read = decisionForm title fields (map (uncurry Decisions.add) <<< read)

decisionForm :: String -> Form.Fields -> (Typed -> Checked (Decisions -> Decisions)) -> Form Void
decisionForm title fields read =
  (Form.new title fields \_ typed -> decide <$> read typed) { confirm = Words.add }

decide :: (Decisions -> Decisions) -> AppM (Either Failure Unit)
decide change = do
  decisions <- asks _.decisions
  Right <$> liftEffect (Shared.modify change decisions)

labelField :: forall widget action. Refused -> HH.HTML widget action
labelField refused =
  Field.text (Field.named Description refused) { initial: "", limit: labelLimit }

labelLimit :: Int
labelLimit = 100
