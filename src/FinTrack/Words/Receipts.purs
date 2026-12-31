-- | Words about receipts.
module FinTrack.Words.Receipts
  ( note
  , refused
  , remove
  , removeQuestion
  , replace
  , title
  , titleOf
  , view
  , viewOf
  ) where

import Prelude

title :: String
title = "Comprovante"

titleOf :: String -> String
titleOf description = "Comprovante de " <> description

view :: String
view = "Ver comprovante"

viewOf :: String -> String
viewOf description = "Ver comprovante de " <> description

note :: String -> String
note description = "Uma foto ou um PDF de até 2 MB para “" <> description <> "”. Fotos grandes são reduzidas."

replace :: String
replace = "Enviar outro troca o atual."

remove :: String
remove = "Remover"

removeQuestion :: String
removeQuestion = "Remover o comprovante? Não dá para desfazer."

refused :: String
refused = "O arquivo não é uma foto (JPEG, PNG ou WebP) nem um PDF."
