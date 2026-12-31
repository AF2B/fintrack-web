-- | Words about files that come and go.
module FinTrack.Words.Files
  ( exportSheet
  , file
  , importSheet
  , preparing
  , report
  , send
  , sending
  ) where

preparing :: String
preparing = "Preparando…"

send :: String
send = "Enviar"

sending :: String
sending = "Enviando…"

file :: String
file = "Arquivo"

exportSheet :: String
exportSheet = "Exportar Excel"

importSheet :: String
importSheet = "Importar planilha"

report :: String
report = "Relatório PDF"
