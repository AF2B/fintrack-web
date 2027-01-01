-- | Goes back in time: a month on another day, and actions that are undone.
module Test.Flow.Journal (spec) where

import Prelude

import FinTrack.Words.Journal as Words
import Test.Json (edited, json)
import Test.Sample (contract, journal)
import Test.Sample as Sample
import Test.Site (Place, accepts, alert, answerNow, button, click, dialog, field, gone, has, hasNot, onSite, received, refuses, region, row, sees, text, untouched, write, (:=), (\>))
import Test.Spec (Spec, describe, it)

spec :: Spec Unit
spec = describe "changes" do
  it "shows a month as it was, and what changed since then" $ onSite address journal \server -> do
    write "2026-04-10" (month \> field Words.on)
    has (month \> row "Saldo") "-R$\x0000A050,00"
    has (month \> row "Saldo") "R$\x0000A03.500,00"
    sees (month \> text (Words.removed "Mercado, 08/04/2026, − R$\x0000A050,00"))
    sees (month \> text (Words.entriesThen 1 "10/04/2026"))
    write "2026-04-11" (month \> field Words.compareWith)
    sees (month \> text (Words.onDay "11/04/2026"))
    sees (month \> text Words.noChange)
    untouched server

  it "explains a day that it cannot show" $ onSite address journal \_ -> do
    write "2025-12-31" (month \> field Words.on)
    sees (month \> text (Words.beforeJournal "01/01/2026"))
    write "" (month \> field Words.on)
    sees (month \> text Words.noDay)
    write "2026-04-10" (month \> field Words.on)
    write "2026-04-09" (month \> field Words.compareWith)
    sees (month \> text Words.reversed)

  it "tells what each action did" $ onSite address journal \_ -> do
    let edition = actions \> row "12/04/2026"
    has edition "1 lançamento alterado"
    has edition "valor de − R$\x0000A01.400,00 para − R$\x0000A01.500,00; nota de vazio para casa"
    hasNot edition "categoria"
    has (actions \> row "11/04/2026") "2 lançamentos excluídos"
    has (actions \> row "11/04/2026") (Words.more 1)
    has (actions \> row "06/04/2026") "criado"

  it "undoes an action once the person agrees" $
    onSite address (journal <> [ accepts (undoing "act-2") ]) \server -> do
      click (actions \> row "11/04/2026" \> button Words.undo)
      has (dialog Words.undoTitle) Words.withoutReceipts
      untouched server
      answerNow server [ "GET /transactions/journal" := withoutActions ]
      click (dialog Words.undoTitle \> button Words.undo)
      gone (dialog Words.undoTitle)
      received server (undoing "act-2") (json "null")
      sees (actions \> text Words.noActions)

  it "only offers to undo the last action of an entry, and tells when it no longer is" $
    onSite address (journal <> [ refuses (undoing "act-3") 409 "changed_since" [] ]) \_ -> do
      sees (actions \> row "06/04/2026")
      gone (actions \> row "06/04/2026" \> button Words.undo)
      click (actions \> row "12/04/2026" \> button Words.undo)
      click (dialog Words.undoTitle \> button Words.undo)
      has (dialog Words.undoTitle \> alert) "Uma ação mais nova mexeu nos mesmos lançamentos."

  it "goes to the older actions and back" $ onSite address journal \_ -> do
    click (actions \> button Words.older)
    sees (actions \> text Words.noActions)
    gone (actions \> button Words.older)
    click (actions \> button Words.newest)
    sees (actions \> row "12/04/2026")
  where
  address = "/alteracoes"
  undoing id = "POST /transactions/journal/" <> id <> "/undo"
  withoutActions = edited """{ "actions": [] }""" (Sample.answer "GET /transactions/journal" contract.journal)

month :: Place
month = region Words.agoTitle

actions :: Place
actions = region Words.actions
