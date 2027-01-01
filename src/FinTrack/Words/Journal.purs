-- | Words about what a person did, and how a month was on another day.
module FinTrack.Words.Journal
  ( actions
  , agoTitle
  , beforeJournal
  , compareWith
  , count
  , created
  , entriesThen
  , explanation
  , happened
  , more
  , newest
  , noActions
  , noChange
  , noDay
  , now
  , older
  , on
  , onDay
  , removed
  , reversed
  , since
  , superseded
  , title
  , turned
  , undo
  , undoQuestion
  , undoTitle
  , what
  , whatChanged
  , withoutReceipts
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Data.String as String

title :: String
title = "Alterações"

agoTitle :: String
agoTitle = "O mês em outro dia"

explanation :: String
explanation = "Como o mês estava no fim de um dia, e o que mudou desde então. Sem um segundo dia, a comparação é com agora."

on :: String
on = "Como estava em"

compareWith :: String
compareWith = "Comparar com"

now :: String
now = "Agora"

onDay :: String -> String
onDay day = "Em " <> day

whatChanged :: String
whatChanged = "O que mudou"

noChange :: String
noChange = "Nenhum lançamento deste mês mudou entre os dois momentos."

entriesThen :: Int -> String -> String
entriesThen howMany day = "Os lançamentos em " <> day <> ": " <> show howMany

noDay :: String
noDay = "Escolha um dia."

beforeJournal :: String -> String
beforeJournal day = "As alterações são guardadas desde " <> day <> ". Escolha esse dia ou um depois dele."

reversed :: String
reversed = "O segundo dia vem antes do primeiro."

actions :: String
actions = "Ações"

since :: String -> String
since day = "Tudo o que criou, mudou ou excluiu lançamentos desde " <> day <> ". Uma ação desfeita também pode ser desfeita."

noActions :: String
noActions = "Nenhuma alteração guardada ainda."

happened :: String
happened = "Quando"

what :: String
what = "O que mudou"

-- | Says how many entries an action created, changed and removed.
count :: { created :: Int, changed :: Int, removed :: Int } -> String
count howMany = String.joinWith ", " $ Array.catMaybes
  [ part howMany.created "criado"
  , part howMany.changed "alterado"
  , part howMany.removed "excluído"
  ]
  where
  part many name
    | many == 0 = Nothing
    | many == 1 = Just ("1 lançamento " <> name)
    | otherwise = Just (show many <> " lançamentos " <> name <> "s")

more :: Int -> String
more howMany = "E mais " <> show howMany <> "."

created :: String -> String
created entry = entry <> ": criado"

removed :: String -> String
removed entry = entry <> ": excluído"

-- | Says what a field was and what it became.
turned :: String -> String -> String -> String
turned field before after = String.toLower field <> " de " <> shown before <> " para " <> shown after
  where
  shown value = if value == "" then "vazio" else value

older :: String
older = "Mais antigas"

newest :: String
newest = "Voltar às mais recentes"

undo :: String
undo = "Desfazer"

undoTitle :: String
undoTitle = "Desfazer ação"

undoQuestion :: String -> String -> String
undoQuestion counted moment = "Desfazer a ação de " <> moment <> " (" <> counted <> ")? Os lançamentos voltam a ser como antes dela."

withoutReceipts :: String
withoutReceipts = "O comprovante e o cupom de um lançamento excluído há mais de 10 minutos não voltam."

superseded :: String
superseded = "Uma ação mais nova mexeu nos mesmos lançamentos"
