-- | Words about the settings.
module FinTrack.Words.Settings
  ( addCategory
  , backup
  , backupName
  , backupNote
  , builtIn
  , categories
  , clear
  , clearConfirm
  , clearNote
  , clearQuestion
  , custom
  , dataTitle
  , familyNote
  , iconHint
  , origin
  , remove
  , removeCategoryQuestion
  , removeCategoryTitle
  , restore
  , restoreConfirm
  , restoreNote
  , restored
  , title
  ) where

import Prelude

familyNote :: String
familyNote = "Esta é a conta da família. Apagar ou restaurar aqui muda os dados de todos."

title :: String
title = "Ajustes"

categories :: String
categories = "Categorias"

addCategory :: String
addCategory = "Nova categoria"

iconHint :: String
iconHint = "🏷️"

origin :: String
origin = "Origem"

builtIn :: String
builtIn = "Do sistema"

custom :: String
custom = "Sua"

remove :: String
remove = "Remover"

removeCategoryTitle :: String
removeCategoryTitle = "Remover categoria"

removeCategoryQuestion :: String -> String
removeCategoryQuestion label = "Remover “" <> label <> "”? Os lançamentos antigos continuam com ela."

dataTitle :: String
dataTitle = "Dados"

backup :: String
backup = "Fazer backup"

backupName :: String
backupName = "fintrack-backup.json"

backupNote :: String
backupNote = "Guarda em um arquivo tudo: lançamentos, comprovantes, contas, histórico, metas e envelopes."

restore :: String
restore = "Restaurar backup"

restoreNote :: String
restoreNote = "Troca TODOS os dados atuais pelos do arquivo: lançamentos, comprovantes, contas, histórico, metas e envelopes. O que o arquivo não tem é apagado. Não dá para desfazer. Aceita também os backups das versões antigas."

restoreConfirm :: String
restoreConfirm = "Trocar tudo"

restored :: Int -> String
restored skipped
  | skipped == 0 = "Backup restaurado."
  | otherwise = "Backup restaurado. " <> show skipped <> " rascunho(s) sem dados completos ficaram de fora."

clear :: String
clear = "Limpar lançamentos"

clearNote :: String
clearNote = "Apaga os lançamentos dos meses abertos, parcelas incluídas. Meses fechados ficam."

clearQuestion :: String
clearQuestion = "Apagar todos os lançamentos dos meses abertos, parcelas incluídas? Não dá para desfazer."

clearConfirm :: String
clearConfirm = "Apagar tudo"
