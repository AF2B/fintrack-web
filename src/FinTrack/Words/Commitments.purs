-- | Words about what a person has already agreed to pay.
module FinTrack.Words.Commitments
  ( addPlan
  , addRecurring
  , anticipate
  , anticipateQuestion
  , anticipateTitle
  , applied
  , apply
  , applyAll
  , comesIn
  , committed
  , committedSoon
  , day
  , deletePlanQuestion
  , deletePlanTitle
  , deleteRecurringQuestion
  , deleteRecurringTitle
  , editRecurring
  , everyMonth
  , firstDate
  , goesOut
  , isLeft
  , lastMonth
  , never
  , next
  , noPlans
  , noRecurring
  , paid
  , plans
  , recurring
  , remaining
  , repeat
  , repeatNote
  , settle
  , settleQuestion
  , settleTitle
  , title
  , totalAmount
  , totals
  ) where

import Prelude

title :: String
title = "Compromissos"

plans :: String
plans = "Parcelamentos"

addPlan :: String
addPlan = "Nova compra parcelada"

noPlans :: String
noPlans = "Nenhum parcelamento em aberto."

totals :: String
totals = "Total comprometido"

committed :: String
committed = "Falta pagar"

committedSoon :: Int -> String
committedSoon months = "Próximos " <> show months <> " meses"

totalAmount :: String
totalAmount = "Valor total"

firstDate :: String
firstDate = "Primeira parcela"

next :: String
next = "Próxima"

remaining :: String
remaining = "Restante"

paid :: Int -> Int -> String
paid paidCount count = show paidCount <> " de " <> show count <> " pagas"

anticipate :: String
anticipate = "Antecipar"

anticipateTitle :: String
anticipateTitle = "Antecipar parcela"

anticipateQuestion :: String -> String
anticipateQuestion description = "Trazer a próxima parcela de “" <> description <> "” para hoje?"

settle :: String
settle = "Quitar"

settleTitle :: String
settleTitle = "Quitar parcelamento"

settleQuestion :: String -> String
settleQuestion description = "Lançar hoje tudo o que falta de “" <> description <> "”? Não dá para desfazer."

deletePlanTitle :: String
deletePlanTitle = "Excluir parcelamento"

deletePlanQuestion :: String -> String
deletePlanQuestion description = "Excluir “" <> description <> "” e as suas parcelas? Não dá para desfazer."

recurring :: String
recurring = "Recorrentes"

addRecurring :: String
addRecurring = "Novo recorrente"

everyMonth :: String
everyMonth = "Todo mês"

comesIn :: String
comesIn = "Entra por mês"

goesOut :: String
goesOut = "Sai por mês"

isLeft :: String
isLeft = "Sobra por mês"

repeat :: String
repeat = "Repetir todo mês"

repeatNote :: String
repeatNote = "Fica em Compromissos, para lançar nos próximos meses. O lançamento deste mês continua como está."

editRecurring :: String
editRecurring = "Editar recorrente"

noRecurring :: String
noRecurring = "Nenhum lançamento recorrente."

day :: Int -> String
day number = "Dia " <> show number

lastMonth :: String
lastMonth = "Último mês"

never :: String
never = "Nunca"

apply :: String
apply = "Lançar"

applyAll :: String
applyAll = "Lançar todos no mês"

applied :: Int -> String
applied count
  | count == 0 = "O mês já tinha todos os recorrentes."
  | otherwise = show count <> " " <> (if count == 1 then "lançamento criado" else "lançamentos criados") <> "."

deleteRecurringTitle :: String
deleteRecurringTitle = "Excluir recorrente"

deleteRecurringQuestion :: String -> String
deleteRecurringQuestion description = "Excluir “" <> description <> "”? Os lançamentos já criados continuam."
