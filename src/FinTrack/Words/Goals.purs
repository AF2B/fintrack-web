-- | Words about goals.
module FinTrack.Words.Goals
  ( add
  , atRisk
  , completed
  , completedOf
  , contribute
  , contributeTitle
  , contributionOf
  , contributions
  , contributionsOf
  , deadline
  , deleteContributionQuestion
  , deleteContributionTitle
  , deleteQuestion
  , deleteTitle
  , edit
  , empty
  , fileName
  , goals
  , importNote
  , importTitle
  , monthly
  , noContributions
  , noDeadline
  , noProjection
  , projected
  , remaining
  , required
  , saved
  , savedOf
  , target
  , title
  , totals
  ) where

import Prelude

title :: String
title = "Metas"

goals :: String
goals = "Metas financeiras"

add :: String
add = "Nova meta"

edit :: String
edit = "Editar meta"

importTitle :: String
importTitle = "Importar metas e envelopes"

importNote :: String
importNote = "Excel (.xlsx, .xls) ou CSV: metas precisam de nome e valor alvo; envelopes, de categoria, mês e limite. Uma meta com o mesmo nome e um envelope do mesmo mês e categoria são substituídos. O resto continua."

fileName :: String
fileName = "metas.xlsx"

empty :: String
empty = "Nenhuma meta criada."

totals :: String
totals = "Total das metas"

saved :: String
saved = "Acumulado"

target :: String
target = "Alvo total"

remaining :: String
remaining = "Restante"

monthly :: String
monthly = "Aporte mensal"

completed :: String
completed = "Concluídas"

atRisk :: String
atRisk = "Em risco"

completedOf :: Int -> Int -> String
completedOf doneCount count = show doneCount <> " de " <> show count

savedOf :: String -> String -> String
savedOf savedAmount targetAmount = savedAmount <> " de " <> targetAmount

deadline :: String
deadline = "Prazo"

noDeadline :: String
noDeadline = "Sem prazo"

required :: String
required = "Aporte necessário"

projected :: String
projected = "Conclusão prevista"

noProjection :: String
noProjection = "Indefinida"

contribute :: String
contribute = "Aportar"

contributeTitle :: String -> String
contributeTitle name = "Aportar em " <> name

contributions :: String
contributions = "Aportes"

contributionsOf :: String -> String
contributionsOf name = "Aportes de " <> name

noContributions :: String
noContributions = "Nenhum aporte. O acumulado veio do valor digitado na meta."

contributionOf :: String -> String -> String
contributionOf amount date = "Excluir o aporte de " <> amount <> ", " <> date

deleteContributionTitle :: String
deleteContributionTitle = "Excluir aporte"

deleteContributionQuestion :: String -> String -> String
deleteContributionQuestion amount date = "Excluir o aporte de " <> amount <> ", de " <> date <> "? O valor sai do acumulado da meta."

deleteTitle :: String
deleteTitle = "Excluir meta"

deleteQuestion :: String -> String
deleteQuestion name = "Excluir “" <> name <> "” e os seus aportes? Não dá para desfazer."
