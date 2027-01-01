-- | Fields that a person fills in: how the services call them, how the screen does, and
-- | what is wrong with a value that was refused.
module FinTrack.Words.Fields
  ( Field(..)
  , code
  , label
  , problem
  ) where

import Prelude

import FinTrack.Words.Forms as Forms

data Field
  = Description
  | Category
  | Direction
  | Amount
  | Date
  | Note
  | Installments
  | DayOfMonth
  | Limit
  | Label
  | Name
  | Kind
  | Target
  | Saved
  | Monthly
  | Deadline
  | Icon
  | Account
  | Initial
  | ClosingDay
  | DueDay
  | From
  | To
  | FirstMonth
  | LastMonth
  | Recurring
  | Plan
  | Link
  | Transaction
  | Product
  | Quantity
  | TripCost

derive instance Eq Field

-- | The name of the field in the services.
code :: Field -> String
code = case _ of
  Description -> "description"
  Category -> "category"
  Direction -> "direction"
  Amount -> "amount_cents"
  Date -> "date"
  Note -> "note"
  Installments -> "installments"
  DayOfMonth -> "day"
  Limit -> "limit_cents"
  Label -> "label"
  Name -> "name"
  Kind -> "kind"
  Target -> "target_cents"
  Saved -> "saved_cents"
  Monthly -> "monthly_cents"
  Deadline -> "deadline"
  Icon -> "icon"
  Account -> "account"
  Initial -> "initial_cents"
  ClosingDay -> "closing_day"
  DueDay -> "due_day"
  From -> "from"
  To -> "to"
  FirstMonth -> "first_month"
  LastMonth -> "last_month"
  Recurring -> "recurring"
  Plan -> "plan"
  Link -> "link"
  Transaction -> "transaction"
  Product -> "product"
  Quantity -> "quantity_e4"
  TripCost -> "trip_cost_cents"

label :: Field -> String
label = case _ of
  Description -> "Descrição"
  Category -> "Categoria"
  Direction -> "Tipo"
  Amount -> "Valor"
  Date -> "Data"
  Note -> "Nota"
  Installments -> "Parcelas"
  DayOfMonth -> "Dia do mês"
  Limit -> "Limite do mês"
  Label -> "Nome"
  Name -> "Nome"
  Kind -> "Tipo"
  Target -> "Valor alvo"
  Saved -> "Acumulado"
  Monthly -> "Aporte mensal"
  Deadline -> "Prazo"
  Icon -> "Ícone"
  Account -> "Conta"
  Initial -> "Valor inicial"
  ClosingDay -> "Dia do fechamento"
  DueDay -> "Dia do vencimento"
  From -> "De"
  To -> "Para"
  FirstMonth -> "A partir de"
  LastMonth -> "Último mês"
  Recurring -> "Recorrente"
  Plan -> "Parcelamento"
  Link -> "Link do QR code"
  Transaction -> "Lançamento"
  Product -> "Produto"
  Quantity -> "Quantidade"
  TripCost -> "Custo de cada ida"

-- | Tells what to type instead.
problem :: Field -> String
problem = case _ of
  Description -> Forms.invalidField
  Category -> Forms.invalidField
  Direction -> Forms.invalidField
  Amount -> "Digite um valor de 0,01 até 1 bilhão, como 1.234,56."
  Date -> Forms.invalidField
  Note -> Forms.invalidField
  Installments -> Forms.invalidField
  DayOfMonth -> Forms.invalidField
  Limit -> "Digite um valor, como 1.234,56."
  Label -> Forms.invalidField
  Name -> Forms.invalidField
  Kind -> Forms.invalidField
  Target -> "Digite um valor de 0,01 até 1 bilhão, como 1.234,56."
  Saved -> "Digite um valor até o alvo."
  Monthly -> "Digite um valor até o que o prazo pede."
  Deadline -> "Escolha o mês atual ou um futuro."
  Icon -> Forms.invalidField
  Account -> Forms.invalidField
  Initial -> "Digite um valor, como 1.234,56 ou -1.234,56."
  ClosingDay -> Forms.invalidField
  DueDay -> Forms.invalidField
  From -> Forms.invalidField
  To -> "Escolha uma conta diferente da primeira."
  FirstMonth -> "Escolha o mês atual ou um futuro."
  LastMonth -> "Escolha o primeiro mês ou um depois dele."
  Recurring -> Forms.invalidField
  Plan -> Forms.invalidField
  Link -> Forms.invalidField
  Transaction -> Forms.invalidField
  Product -> Forms.invalidField
  Quantity -> "Digite uma quantidade, como 2 ou 0,5."
  TripCost -> "Digite um valor, como 10,00."
