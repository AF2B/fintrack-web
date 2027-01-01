-- | How the screen calls what the services know by a code or an identifier.
module FinTrack.Ui.Names
  ( account
  , accountDetail
  , amount
  , archiveOrigin
  , budgetStatus
  , category
  , direction
  , entry
  , goalKind
  , goalStatus
  , isOnlyIncome
  , option
  , selectableAccounts
  , selectableCategories
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), maybe)
import FinTrack.Server.Accounts (Account)
import FinTrack.Server.Budgets (Status(..))
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Entries (Direction(..), EntryRow)
import FinTrack.Server.Goals as Goals
import FinTrack.Server.History (Origin(..))
import FinTrack.Server.Remote (Remote)
import FinTrack.Server.Remote as Remote
import FinTrack.Ui.Html (detail)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (AccountId, CategoryId)
import FinTrack.Value.Id as Id
import FinTrack.Words.Accounts as Accounts
import FinTrack.Words.Forms as Forms
import Halogen.HTML as HH

account :: Array Account -> AccountId -> String
account accounts id = maybe Accounts.unknown _.name (Array.find ((_ == id) <<< _.id) accounts)

-- | The account of an item, below it. Silent until the accounts are known: before that,
-- | any of them would look removed.
accountDetail :: forall widget action. Remote (Array Account) -> Maybe AccountId -> HH.HTML widget action
accountDetail accounts id = case Remote.loaded accounts, id of
  Just known, Just chosen -> detail [ HH.text (account known chosen) ]
  _, _ -> HH.text ""

category :: Array Category -> CategoryId -> String
category categories id = maybe (Id.toText id) name (Array.find ((_ == id) <<< _.id) categories)
  where
  name { icon, label } = icon <> " " <> label

-- | An option of a list. One that was removed says so: another one may have the same
-- | name now.
option :: forall rest. { removed :: Boolean | rest } -> String -> String
option { removed } name = if removed then Forms.removedOption name else name

-- | The accounts that can be chosen: the removed ones only serve what already uses them.
selectableAccounts :: Maybe AccountId -> Array Account -> Array Account
selectableAccounts current = Array.filter \{ id, removed } -> not removed || Just id == current

selectableCategories :: Maybe CategoryId -> Array Category -> Array Category
selectableCategories current = Array.filter \{ id, removed } -> not removed || Just id == current

-- | Whether a category is only of money that comes in, such as a salary.
isOnlyIncome :: Array Category -> Maybe CategoryId -> Boolean
isOnlyIncome categories chosen = Array.any (\{ id, income } -> income && Just id == chosen) categories

direction :: Direction -> String
direction = case _ of
  Expense -> "Saída"
  Income -> "Entrada"

sign :: Direction -> String
sign = case _ of
  Expense -> "−"
  Income -> "+"

-- | An amount with the sign of its direction.
amount :: forall rest. { direction :: Direction, amount :: Cents | rest } -> String
amount movement = sign movement.direction <> " " <> Cents.format movement.amount

goalKind :: Goals.Kind -> String
goalKind = case _ of
  Goals.Reserve -> "Reserva"
  Goals.Purchase -> "Compra"
  Goals.Debt -> "Dívida"
  Goals.Investment -> "Investimento"

goalStatus :: Goals.Status -> String
goalStatus = case _ of
  Goals.Completed -> "Concluída"
  Goals.Overdue -> "Atrasada"
  Goals.AtRisk -> "Em risco"
  Goals.Attention -> "Atenção"
  Goals.InProgress -> "Em andamento"

archiveOrigin :: Origin -> String
archiveOrigin = case _ of
  ClosedMonth -> "Mês fechado"
  ImportedFile -> "Arquivo importado"

budgetStatus :: Status -> String
budgetStatus = case _ of
  Unlimited -> "Sem limite"
  Within -> "Dentro do limite"
  Close -> "Perto do limite"
  Over -> "Acima do limite"

-- | Tells an entry from the others, for who does not see its line.
entry :: forall rest. Record (EntryRow rest) -> String
entry transaction = transaction.description <> ", " <> Calendar.formatDay transaction.date
  <> ", "
  <> Cents.format transaction.amount
