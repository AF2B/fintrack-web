-- | Words about what is about to happen.
module FinTrack.Words.Forecast
  ( explanation
  , final
  , month
  , notRecorded
  , overdue
  , statementOf
  , title
  , upcoming
  , upcomingExplanation
  ) where

import Prelude

title :: String
title = "Previsão de saldo"

explanation :: String
explanation = "Conta o valor inicial das contas, o que já está lançado, as parcelas e os recorrentes. Gasto do dia a dia que ainda não aconteceu não entra."

month :: String
month = "Mês"

final :: String
final = "Saldo final"

upcoming :: String
upcoming = "Contas a vencer"

upcomingExplanation :: Int -> String
upcomingExplanation days = "De hoje até daqui a " <> show days <> " dias."

statementOf :: String -> String
statementOf name = "Fatura · " <> name

overdue :: String
overdue = "Vencida"

notRecorded :: String
notRecorded = "Recorrente ainda não lançado"
