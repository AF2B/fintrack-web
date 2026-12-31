-- | Words about the history.
module FinTrack.Words.History
  ( accumulated
  , archives
  , clear
  , clearConfirm
  , clearQuestion
  , close
  , closeQuestion
  , deleteQuestion
  , deleteTitle
  , empty
  , entries
  , fileName
  , importNote
  , importTitle
  , month
  , monthCount
  , monthFileName
  , monthReportName
  , monthlyExpense
  , monthlyIncome
  , months
  , period
  , registeredOn
  , remove
  , reopen
  , reopenQuestion
  , reportName
  , spending
  , spendingByMonth
  , title
  , totals
  , year
  , years
  ) where

import Prelude

title :: String
title = "Histórico"

empty :: String
empty = "Feche um mês ou importe um arquivo para comparar os períodos."

totals :: String
totals = "Total do histórico"

entries :: String
entries = "Lançamentos"

accumulated :: String
accumulated = "Saldo acumulado"

months :: String
months = "Mês a mês"

month :: String
month = "Mês"

years :: String
years = "Ano a ano"

year :: String
year = "Ano"

monthCount :: String
monthCount = "Meses"

monthlyIncome :: String
monthlyIncome = "Entradas por mês"

monthlyExpense :: String
monthlyExpense = "Saídas por mês"

spending :: String
spending = "Gastos por categoria"

spendingByMonth :: String
spendingByMonth = "Gastos por categoria, mês a mês"

archives :: String
archives = "Períodos arquivados"

period :: String
period = "Período"

registeredOn :: String
registeredOn = "Registrado em"

importTitle :: String
importTitle = "Importar lançamentos"

importNote :: String
importNote = "OFX, Excel, LibreOffice ou CSV, do banco ou feito por você. Uma planilha só precisa de uma coluna de data e uma de valor; se tiver uma coluna Conta, cada lançamento entra na conta com esse nome e conta no saldo dela. Os lançamentos entram só no histórico; para gravar nos meses em aberto, use “Importar extrato”, na Planilha. Um arquivo com o nome de outro já importado toma o lugar dele. Se um arquivo tiver problema, nenhum é gravado."

fileName :: String
fileName = "historico.xlsx"

reportName :: String
reportName = "fintrack-historico.pdf"

monthReportName :: String -> String
monthReportName monthName = "fintrack-" <> monthName <> ".pdf"

monthFileName :: String -> String
monthFileName monthName = monthName <> ".xlsx"

deleteTitle :: String
deleteTitle = "Remover arquivo"

deleteQuestion :: String -> String
deleteQuestion name = "Remover “" <> name <> "” e os seus lançamentos? Não dá para desfazer."

remove :: String
remove = "Remover"

clear :: String
clear = "Limpar histórico"

clearQuestion :: String
clearQuestion = "Apagar todos os meses fechados e arquivos importados, com os seus lançamentos? Não dá para desfazer."

clearConfirm :: String
clearConfirm = "Apagar tudo"

close :: String
close = "Fechar mês"

closeQuestion :: String -> String
closeQuestion monthName = "Fechar " <> monthName <> "? Os lançamentos ficam só para leitura até reabrir o mês."

reopen :: String
reopen = "Reabrir mês"

reopenQuestion :: String -> String
reopenQuestion monthName = "Reabrir " <> monthName <> "? Os lançamentos voltam a poder mudar, e o mês sai do histórico."
