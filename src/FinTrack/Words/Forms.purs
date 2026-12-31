-- | Words about every form.
module FinTrack.Words.Forms
  ( amountHint
  , cancel
  , close
  , delete
  , edit
  , invalidField
  , monthHint
  , removedOption
  , save
  , saving
  ) where

import Prelude

removedOption :: String -> String
removedOption name = name <> " (excluída)"

save :: String
save = "Salvar"

saving :: String
saving = "Salvando…"

cancel :: String
cancel = "Cancelar"

close :: String
close = "Fechar"

delete :: String
delete = "Excluir"

edit :: String
edit = "Editar"

invalidField :: String
invalidField = "Confira este campo."

monthHint :: String
monthHint = "AAAA-MM"

amountHint :: String
amountHint = "Ex.: 1.234,56"
