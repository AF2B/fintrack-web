-- | Words about the import of a file into the open months.
module FinTrack.Words.Batch
  ( all
  , categoryOf
  , choose
  , closed
  , closedMonth
  , count
  , createAccount
  , importFile
  , more
  , note
  , repeated
  , repeats
  , review
  , reviewNote
  , reviewTitle
  , save
  , title
  , unknownAccounts
  ) where

import Prelude

importFile :: String
importFile = "Importar extrato"

title :: String
title = "Importar para os meses em aberto"

note :: String
note = "OFX, Excel, LibreOffice ou CSV, do banco ou feito por você. Uma planilha só precisa de uma coluna de data e uma de valor; se tiver uma coluna Conta, cada lançamento vai para a conta com esse nome. Você confere tudo antes de gravar."

review :: String
review = "Conferir"

reviewTitle :: String
reviewTitle = "Conferir lançamentos"

reviewNote :: String
reviewNote = "Trocar uma categoria vale para todos os que têm a mesma descrição."

unknownAccounts :: String
unknownAccounts = "O arquivo cita contas que você ainda não tem. Uma conta nova começa com zero."

createAccount :: String -> String
createAccount name = "Criar a conta " <> name

repeated :: Int -> String
repeated howMany
  | howMany == 1 = "1 parece já lançado e ficou desmarcado."
  | otherwise = show howMany <> " parecem já lançados e ficaram desmarcados."

closed :: Int -> String
closed howMany
  | howMany == 1 = "1 é de um mês fechado. Reabra o mês para importar."
  | otherwise = show howMany <> " são de meses fechados. Reabra o mês para importar."

all :: String
all = "Marcar todos"

choose :: String -> String -> String
choose description date = "Importar " <> description <> ", " <> date

categoryOf :: String -> String -> String
categoryOf description date = "Categoria de " <> description <> ", " <> date

repeats :: String -> String
repeats description = "Já lançado: " <> description

closedMonth :: String
closedMonth = "Mês fechado"

more :: Int -> String
more howMany = "Mostrar mais " <> show howMany

count :: Int -> Int -> String
count marked total = show marked <> " de " <> show total <> " marcados"

save :: Int -> String
save howMany
  | howMany == 1 = "Gravar 1 lançamento"
  | otherwise = "Gravar " <> show howMany <> " lançamentos"
