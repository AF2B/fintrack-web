-- | Words about the comparison with the month before.
module FinTrack.Words.Changes
  ( difference
  , less
  , more
  , previousMonth
  , same
  , thisMonth
  , title
  , until
  ) where

import Prelude

title :: String
title = "O que mudou"

thisMonth :: String
thisMonth = "Este mês"

previousMonth :: String
previousMonth = "Mês anterior"

difference :: String
difference = "Diferença"

more :: String -> String -> String
more amount month = "Você gastou " <> amount <> " a mais que em " <> month <> "."

less :: String -> String -> String
less amount month = "Você gastou " <> amount <> " a menos que em " <> month <> "."

same :: String -> String
same month = "Você gastou o mesmo que em " <> month <> "."

until :: Int -> String
until day = "Os dois meses contam só até o dia " <> show day <> "."
