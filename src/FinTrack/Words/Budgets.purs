-- | Words about the budgets of a month.
module FinTrack.Words.Budgets
  ( available
  , copy
  , limit
  , noLimit
  , pressure
  , removeNote
  , set
  , setTitle
  , spent
  , title
  , totalLimit
  , totals
  , unplanned
  , usage
  , used
  , usual
  ) where

import Prelude

title :: String
title = "Envelopes do mês"

totals :: String
totals = "Total dos envelopes"

totalLimit :: String
totalLimit = "Limite total"

unplanned :: String
unplanned = "Fora dos envelopes"

limit :: String
limit = "Limite"

spent :: String
spent = "Gasto"

available :: String
available = "Disponível"

used :: String
used = "Usado"

noLimit :: String
noLimit = "—"

copy :: String
copy = "Copiar limites anteriores"

set :: String
set = "Definir"

setTitle :: String -> String
setTitle category = "Limite de " <> category

removeNote :: String
removeNote = "Deixe vazio para tirar o limite."

usual :: String -> Int -> String
usual average months
  | months == 1 = "No mês anterior com gastos, foram " <> average <> "."
  | otherwise = "Você costuma gastar " <> average <> " por mês (média de " <> show months <> " meses)."

pressure :: String
pressure = "Orçamentos sob pressão"

usage :: String -> String -> String -> String
usage spentAmount limitAmount share = spentAmount <> " de " <> limitAmount <> " · " <> share
