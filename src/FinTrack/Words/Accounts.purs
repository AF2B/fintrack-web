-- | Words about accounts: where a person keeps money.
module FinTrack.Words.Accounts
  ( accounts
  , add
  , all
  , balance
  , cardDays
  , carried
  , closed
  , closesOn
  , deleteQuestion
  , deleteTitle
  , deleteTransferQuestion
  , deleteTransferTitle
  , dueOn
  , edit
  , editTransfer
  , empty
  , entries
  , entriesOf
  , fromFile
  , initial
  , initialHint
  , isCard
  , next
  , noTransfers
  , none
  , note
  , ofStatement
  , open
  , paid
  , pay
  , payOf
  , remaining
  , route
  , scheduled
  , scheduledPart
  , state
  , statementNote
  , statementsOf
  , title
  , transfer
  , transfers
  , unknown
  ) where

import Prelude

title :: String
title = "Contas"

accounts :: String
accounts = "Onde está o dinheiro"

add :: String
add = "Nova conta"

edit :: String
edit = "Editar conta"

empty :: String
empty = "Nenhuma conta. Crie uma para cada lugar onde você guarda dinheiro, como o banco e a carteira."

note :: String
note = "O saldo é o de hoje. Lançamentos sem conta não entram em nenhum deles."

balance :: String
balance = "Saldo hoje"

initial :: String
initial = "Valor inicial"

initialHint :: String
initialHint = "Antes do primeiro lançamento. Use - se devia"

isCard :: String
isCard = "É um cartão de crédito"

cardDays :: Int -> Int -> String
cardDays closingDay dueDay = "Cartão · fecha dia " <> show closingDay <> ", vence dia " <> show dueDay

statementsOf :: String -> String
statementsOf name = "Faturas · " <> name

entries :: String
entries = "Lançamentos"

entriesOf :: String -> String
entriesOf dueDay = "Lançamentos da fatura de " <> dueDay

statementNote :: String
statementNote = "Compra no dia do fechamento entra na fatura seguinte. Pagar é uma transferência para o cartão: não conta como gasto de novo, e cobre primeiro a fatura mais antiga."

closesOn :: String
closesOn = "Fecha em"

dueOn :: String
dueOn = "Vence em"

state :: String
state = "Situação"

closed :: String
closed = "Fechada"

paid :: String
paid = "Paga"

scheduled :: String
scheduled = "Pagamento agendado"

scheduledPart :: String -> String
scheduledPart amount = amount <> " agendados"

carried :: String -> String
carried amount = "Mais " <> amount <> " de antes destas faturas"

remaining :: String -> String
remaining amount = "Falta " <> amount

open :: String
open = "Aberta"

next :: String
next = "Futura"

pay :: String
pay = "Pagar"

payOf :: String -> String
payOf dueDay = "Pagar a fatura de " <> dueDay

deleteTitle :: String
deleteTitle = "Excluir conta"

deleteQuestion :: String -> String
deleteQuestion name = "Excluir a conta “" <> name <> "”? Os lançamentos dela continuam na planilha, com o nome dela."

none :: String
none = "Sem conta"

all :: String
all = "Todas"

unknown :: String
unknown = "Conta excluída"

transfers :: String
transfers = "Transferências"

transfer :: String
transfer = "Transferir"

editTransfer :: String
editTransfer = "Editar transferência"

noTransfers :: String
noTransfers = "Nenhuma transferência. Passar dinheiro de uma conta para outra não conta como gasto."

deleteTransferTitle :: String
deleteTransferTitle = "Excluir transferência"

deleteTransferQuestion :: String -> String -> String
deleteTransferQuestion from to = "Excluir a transferência de “" <> from <> "” para “" <> to <> "”? O dinheiro volta para a primeira."

route :: String -> String -> String
route from to = from <> ", " <> to

ofStatement :: String
ofStatement = "Conta do extrato"

fromFile :: String
fromFile = "A que está no arquivo"
