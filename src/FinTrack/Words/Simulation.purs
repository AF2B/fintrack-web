-- | Words about the simulator.
module FinTrack.Words.Simulation
  ( add
  , buy
  , changeRecurring
  , everyMonth
  , problem
  , settle
  , average
  , balance
  , card
  , cards
  , changeLiving
  , changed
  , changes
  , clear
  , current
  , dueOn
  , endNote
  , endsNote
  , explanation
  , final
  , goals
  , goalsCovered
  , goalsLate
  , installmentsNote
  , living
  , livingNote
  , livingTitle
  , lowest
  , measure
  , monthCount
  , monthly
  , months
  , negative
  , never
  , newAmount
  , noChanges
  , noPlans
  , noRecurring
  , planOption
  , purchase
  , recurringChanged
  , recurringEnded
  , remove
  , removeOf
  , result
  , settlement
  , settlementAmount
  , settlementNote
  , title
  ) where

import Prelude

import Data.Maybe (Maybe(..))
import FinTrack.Decisions (Problem(..))

title :: String
title = "E se?"

months :: String
months = "Período"

monthCount :: Int -> String
monthCount monthsValue = show monthsValue <> " meses"

changes :: String
changes = "O que mudaria"

explanation :: String
explanation = "Teste uma decisão antes de tomar. Nada aqui é lançado na planilha."

buy :: String
buy = "Comprar algo"

everyMonth :: String
everyMonth = "Novo ganho ou gasto"

changeRecurring :: String
changeRecurring = "Mudar um recorrente"

settle :: String
settle = "Quitar parcelamento"

problem :: Problem -> String
problem = case _ of
  RefusedNow -> "Não vale mais. Tire para ver o resultado."
  TooLate -> "Começa depois do período: não muda o resultado."

noChanges :: String
noChanges = "Nenhuma mudança ainda. O resultado abaixo é o que já está a caminho."

remove :: String
remove = "Tirar"

removeOf :: String -> String
removeOf label = "Tirar " <> label

clear :: String
clear = "Limpar tudo"

add :: String
add = "Simular"

purchase :: String -> Int -> String -> String
purchase amount installments date
  | installments == 1 = amount <> " em " <> date
  | otherwise = amount <> " em " <> show installments <> "x desde " <> date

monthly :: String -> String -> Maybe String -> String
monthly amount from = case _ of
  Nothing -> amount <> " por mês desde " <> from
  Just until -> amount <> " por mês, de " <> from <> " até " <> until

recurringChanged :: String -> String -> String
recurringChanged amount from = "Passa a " <> amount <> " desde " <> from

recurringEnded :: String -> String
recurringEnded from = "Acaba em " <> from

settlement :: String -> String
settlement amount = "Quitar hoje por " <> amount

installmentsNote :: String
installmentsNote = "1 é à vista."

endsNote :: String
endsNote = "Vazio para não acabar."

newAmount :: String
newAmount = "Novo valor"

endNote :: String
endNote = "Vazio para cancelar."

settlementAmount :: String
settlementAmount = "Valor para quitar"

settlementNote :: String
settlementNote = "O que pedem hoje pelo que falta, já com o desconto."

planOption :: String -> String -> String
planOption label remaining = label <> " · faltam " <> remaining

noRecurring :: String
noRecurring = "Nenhum recorrente em Compromissos."

noPlans :: String
noPlans = "Nenhum parcelamento em aberto."

result :: String
result = "Resultado"

current :: String
current = "Como está"

changed :: String
changed = "Com as mudanças"

average :: String
average = "Sobra por mês"

lowest :: String
lowest = "Menor saldo"

final :: String
final = "Saldo no fim"

negative :: String
negative = "Fica no vermelho em"

never :: String
never = "Nunca"

measure :: String
measure = "O que olhar"

balance :: String
balance = "Saldo no fim do mês"

living :: String -> String
living amount = "Conta também " <> amount <> " por mês de gasto do dia a dia."

livingNote :: String
livingNote = "Sem parcelas e recorrentes, que já entram na conta. Vazio para usar a média dos últimos 3 meses."

livingTitle :: String
livingTitle = "Gasto do dia a dia"

changeLiving :: String
changeLiving = "Mudar"

goals :: String -> String
goals monthlyText = "Suas metas pedem " <> monthlyText <> " por mês."

goalsCovered :: String
goalsCovered = "A sobra cobre esse valor."

goalsLate :: String
goalsLate = "A sobra não cobre esse valor: as metas atrasam."

cards :: String
cards = "Faturas que crescem"

card :: String
card = "Cartão"

dueOn :: String
dueOn = "Vencimento"
