-- | Words about the entries of a month.
module FinTrack.Words.Entries
  ( actions
  , add
  , all
  , allDirections
  , clearFilter
  , copy
  , copyNote
  , count
  , deleteManyQuestion
  , deleteMarked
  , deleteQuestion
  , deleteTitle
  , deleted
  , deletedMany
  , edit
  , empty
  , everyMonth
  , filter
  , found
  , foundCount
  , foundNothing
  , from
  , installment
  , mark
  , markAll
  , marked
  , move
  , moveTo
  , noMatch
  , openMonth
  , openMonthOf
  , order
  , search
  , searchHint
  , suggested
  , tagCount
  , tagHint
  , tags
  , title
  , to
  , undo
  , unmark
  ) where

import Prelude

title :: String
title = "Lançamentos"

add :: String
add = "Novo lançamento"

edit :: String
edit = "Editar lançamento"

suggested :: String
suggested = "Sugerida pela descrição"

copy :: String
copy = "Fazer uma cópia"

copyNote :: String
copyNote = "Mude o que for diferente e salve. O lançamento original continua como está."

deleteTitle :: String
deleteTitle = "Excluir lançamento"

deleteQuestion :: String -> String -> String -> String
deleteQuestion description date amount = "Excluir “" <> description <> "”, de " <> date <> ", no valor de " <> amount <> "?"

deleted :: String -> String
deleted description = "“" <> description <> "” foi excluído."

deletedMany :: Int -> String
deletedMany howMany = show howMany <> " lançamentos excluídos."

undo :: String
undo = "Desfazer"

mark :: String -> String -> String
mark description date = "Marcar " <> description <> ", " <> date

markAll :: String
markAll = "Marcar todos os da lista"

marked :: Int -> String
marked howMany = show howMany <> " " <> (if howMany == 1 then "marcado" else "marcados")

unmark :: String
unmark = "Desmarcar"

moveTo :: String
moveTo = "Trocar para…"

move :: String
move = "Trocar"

deleteMarked :: String
deleteMarked = "Excluir os marcados"

deleteManyQuestion :: Int -> String
deleteManyQuestion howMany
  | howMany == 1 = "Excluir o lançamento marcado?"
  | otherwise = "Excluir os " <> show howMany <> " lançamentos marcados?"

empty :: String
empty = "Nenhum lançamento neste mês."

noMatch :: String
noMatch = "Nenhum lançamento com este filtro."

filter :: String
filter = "Filtro dos lançamentos"

search :: String
search = "Buscar"

searchHint :: String
searchHint = "Descrição ou nota"

all :: String
all = "Todas"

allDirections :: String
allDirections = "Todos"

order :: String
order = "Ordem"

from :: String
from = "De"

to :: String
to = "Até"

tags :: String
tags = "Etiquetas"

tagCount :: Int -> String
tagCount howMany = show howMany <> " " <> (if howMany == 1 then "lançamento" else "lançamentos")

tagHint :: String
tagHint = "Escreva #viagem para criar uma etiqueta"

clearFilter :: String
clearFilter = "Limpar filtro"

everyMonth :: String
everyMonth = "Procurar em todos os meses"

found :: String
found = "Em todos os meses"

foundNothing :: String
foundNothing = "Nenhum lançamento em nenhum mês."

foundCount :: Int -> Int -> String
foundCount listed total
  | listed == total = tagCount total
  | otherwise = "Os " <> show listed <> " mais recentes de " <> show total

openMonth :: String
openMonth = "Abrir mês"

openMonthOf :: String -> String -> String
openMonthOf description date = "Abrir o mês de " <> description <> ", " <> date

actions :: String
actions = "Ações"

count :: Int -> Int -> String
count shown total
  | shown == total = show total <> " no mês"
  | otherwise = show shown <> " de " <> show total <> " no mês"

installment :: Int -> Int -> String
installment number howMany = show number <> "/" <> show howMany
