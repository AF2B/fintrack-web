-- | Words about the sheet of a month.
module FinTrack.Words.Home
  ( balance
  , closed
  , expense
  , income
  , month
  , noIncome
  , noSpending
  , spending
  , spendingRate
  , summary
  , title
  ) where

title :: String
title = "Planilha"

month :: String
month = "Mês"

closed :: String
closed = "Mês fechado"

summary :: String
summary = "Resumo do mês"

balance :: String
balance = "Saldo"

income :: String
income = "Entradas"

expense :: String
expense = "Saídas"

spendingRate :: String
spendingRate = "Renda gasta"

noIncome :: String
noIncome = "—"

spending :: String
spending = "Para onde foi"

noSpending :: String
noSpending = "Nenhuma saída neste mês."
