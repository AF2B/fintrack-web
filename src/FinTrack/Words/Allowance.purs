-- | Words about what a person can spend today.
module FinTrack.Words.Allowance
  ( account
  , cardPayment
  , cash
  , late
  , missing
  , reserved
  , tightest
  , title
  , untilDay
  , untilIncome
  ) where

import Prelude

title :: String
title = "Quanto posso gastar hoje"

-- | What the page says to open the account.
account :: String
account = "Ver a conta"

untilIncome :: String -> String -> String -> String
untilIncome day description amount =
  "Conta tudo o que vence até " <> day <> ", véspera de " <> description <> " (" <> amount <> ")."

untilDay :: String -> String
untilDay day = "Conta tudo o que vence até " <> day <> ". Nenhum recebimento previsto até lá."

missing :: String -> String -> String
missing amount day = "Faltam " <> amount <> " em " <> day <> ", mesmo sem gastar mais nada."

tightest :: String -> String
tightest day = "O dia mais apertado é " <> day <> ": o valor é o que sobra nele."

late :: String -> String -> String
late description day = description <> ", de " <> day <> ", ainda não foi lançado e ficou de fora."

cash :: String
cash = "Dinheiro hoje, sem os cartões"

reserved :: String
reserved = "Guardar para as metas neste mês"

cardPayment :: String -> String
cardPayment name = "Pagamento de cartão · " <> name
