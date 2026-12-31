-- | The forms of an account and of a transfer.
module FinTrack.Page.Accounts.Forms
  ( TransferOrigin(..)
  , account
  , fewestAccounts
  , transfer
  ) where

import Prelude

import Control.Alt ((<|>))
import Data.Array as Array
import Data.Maybe (Maybe(..), fromMaybe, isNothing, maybe)
import Data.Validation.Semigroup (andThen)
import FinTrack.Env as Env
import FinTrack.Server.Accounts (Account, AccountInput, Transfer, TransferInput)
import FinTrack.Server.Accounts as Accounts
import FinTrack.Ui.CardDays as CardDays
import FinTrack.Ui.Field as Field
import FinTrack.Ui.Form (Form)
import FinTrack.Ui.Form as Form
import FinTrack.Ui.Movement as Movement
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Typed (Checked, Typed)
import FinTrack.Ui.Typed as Typed
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (AccountId)
import FinTrack.Value.Id as Id
import FinTrack.Words.Accounts as Words
import FinTrack.Words.Fields (Field(..))
import Halogen.HTML as HH
import Halogen.HTML.Properties as HP

-- | Creates an account, or changes the one that is given.
account :: Maybe Account -> Form Void
account existing = Form.new title fields \_ typed -> save <$> readAccount typed
  where
  title = if isNothing existing then Words.add else Words.edit
  save input = case existing of
    Nothing -> void <$> Env.send (Accounts.create input)
    Just { id } -> Env.send (Accounts.update id input)

  fields :: Form.Fields
  fields refused =
    [ Field.text (Field.named Name refused)
        { initial: maybe "" _.name existing, limit: nameLimit }
    , Field.input ((Field.named Initial refused) { isRequired = false })
        [ HP.attr (HH.AttrName "autocomplete") "off"
        , HP.placeholder Words.initialHint
        , Field.starting (maybe "" (Cents.write <<< _.initial) existing)
        ]
    , CardDays.draw { initial: _.card =<< existing, refused }
    ]

nameLimit :: Int
nameLimit = 40

readAccount :: Typed -> Checked AccountInput
readAccount typed = ado
  initial <- Typed.signedAmount Initial typed
  card <- CardDays.read typed
  in { name: Typed.text Name typed, initial, card }

data TransferOrigin
  = Usual
  | Paying { card :: AccountId, amount :: Cents }
  | Correcting Transfer

-- | With only one account, there is nowhere to send money to.
fewestAccounts :: Int
fewestAccounts = 2

-- | Moves money between two accounts, or corrects a transfer.
transfer
  :: Array Account -- ^ at least two
  -> Day -- ^ the day of a new one
  -> TransferOrigin
  -> Form Void
transfer accounts today origin = Form.new title fields \key typed ->
  save key <$> readTransfer typed
  where
  { title, from, to, amount, date, note } = startOf accounts today origin
  save key input = case origin of
    Usual -> Env.send (Accounts.createTransfer key input)
    Paying _ -> Env.send (Accounts.createTransfer key input)
    Correcting { id } -> Env.send (Accounts.updateTransfer id input)

  fields :: Form.Fields
  fields refused =
    [ Field.choice (Field.named From refused) (maybe "" Id.toText from) places
    , Field.choice (Field.named To refused) (maybe "" Id.toText to) places
    , Field.amount (Field.named Amount refused) amount
    , Field.day (Field.named Date refused) date
    , Field.text ((Field.named Note refused) { isRequired = false })
        { initial: note, limit: Movement.noteLimit }
    ]
  places = map place accounts
  place known = { value: Id.toText known.id, label: Names.option known known.name }

type Start =
  { title :: String
  , from :: Maybe AccountId
  , to :: Maybe AccountId
  , amount :: Maybe Cents
  , date :: Day
  , note :: String
  }

startOf :: Array Account -> Day -> TransferOrigin -> Start
startOf accounts today = case _ of
  Usual -> towards (_.id <$> Array.index accounts 1) Nothing
  Paying { card, amount } -> towards (Just card) (Just amount)
  Correcting { from, to, amount, date, note } ->
    { title: Words.editTransfer, from: Just from, to: Just to, amount: Just amount, date, note }
  where
  towards to amount =
    { title: Words.transfer, from: usualSource to accounts, to, amount, date: today, note: "" }

-- | A card is paid with money, and only rarely with another card.
usualSource :: Maybe AccountId -> Array Account -> Maybe AccountId
usualSource to accounts = _.id <$> (Array.find (isNothing <<< _.card) others <|> Array.head others)
  where
  others = Array.filter ((_ /= to) <<< Just <<< _.id) accounts

readTransfer :: Typed -> Checked TransferInput
readTransfer typed = places `andThen` \{ from, to } -> ado
  amount <- Typed.amount Amount typed
  date <- Typed.day Date typed
  in { from, to, amount, date, note: Typed.text Note typed }
  where
  places = fromMaybe (Typed.refuse To) do
    from <- Typed.account From typed
    to <- Typed.account To typed
    if from == to then Nothing else Just (pure { from, to })
