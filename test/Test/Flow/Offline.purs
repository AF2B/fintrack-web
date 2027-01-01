-- | Writes entries without a network, and sends them once it is back.
module Test.Flow.Offline (spec) where

import Prelude

import Data.Argonaut.Core as Json
import Data.Array as Array
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import FinTrack.Words.Entries as Entries
import FinTrack.Words.Forms as Forms
import FinTrack.Words.Offline as Words
import Test.Json (json)
import Test.Sample (bareHome, object, rent)
import Test.Site (Answers, Place, Server, alert, answerNow, button, choose, click, comeBack, cutNetwork, dialog, field, fillStorage, gone, has, onSite, onVisits, option, received, receivedOnly, refuses, region, restoreNetwork, row, sees, sentTo, text, untouched, value, write, (:=), (\>))
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

spec :: Spec Unit
spec = describe "without a network" do
  it "a new entry waits, and is sent once the network is back" $ onSite "/" accepting \server -> do
    writeOffline server
    sees (text Words.notice)
    has (waiting \> row "Cinema") "− R$ 45,00"
    has (waiting \> row "Cinema") Words.willSend
    comeBackWithNetwork server
    gone waiting
    gone (text Words.notice)
    receivedOnly server "POST /transactions"
      [ json
          """{ "description": "Cinema", "category": "lazer", "direction": "saida",
               "amount_cents": 4500, "date": "2026-04-20", "note": "" }"""
      ]

  it "the site opens with what it remembers, and what waited is still there" $
    onVisits "/" accepting
      [ writeOffline
      , \server -> do
          sees (waiting \> row "Cinema")
          click (button Entries.add)
          sees (adding \> option "Lazer")
          click (adding \> button Forms.cancel)
          gone adding
          comeBackWithNetwork server
          gone waiting
          sees (region Entries.title \> row "Aluguel")
          received server "POST /transactions" (json """{ "description": "Cinema" }""")
      ]

  it "an entry of a closed month tells why it waits, and goes with the same key once changed" $
    onSite "/" refusing \server -> do
      writeOffline server
      comeBackWithNetwork server
      has (waiting \> row "Cinema") "O mês está fechado."
      answerNow server [ "POST /transactions" := rent ]
      click (waiting \> button "Editar Cinema")
      value (editing \> field "Valor") "45,00"
      write "2026-05-02" (editing \> field "Data")
      click (editing \> button Forms.save)
      gone editing
      gone waiting
      received server "POST /transactions" (json """{ "description": "Cinema", "date": "2026-05-02" }""")
      keys <- map _.key <<< Array.filter ((_ == "POST") <<< _.method) <$> sentTo server
      Array.length keys `shouldEqual` 2
      Array.length (Array.nub keys) `shouldEqual` 1

  it "a refused entry is sent again when the person asks" $ onSite "/" refusing \server -> do
    writeOffline server
    comeBackWithNetwork server
    has (waiting \> row "Cinema") "O mês está fechado."
    answerNow server [ "POST /transactions" := rent ]
    click (waiting \> button Words.sendNow)
    gone waiting

  it "an entry is discarded after a confirmation" $ onSite "/" accepting \server -> do
    writeOffline server
    click (waiting \> button "Descartar Cinema")
    click (dialog Words.discardTitle \> button Words.discard)
    gone waiting
    comeBackWithNetwork server
    gone (text Words.notice)
    untouched server

  it "what waits is never sent by somebody else" $
    onSite "/" (accepting <> [ sessionOf "ana@example.com" ]) \server -> do
      sees (text "ana@example.com")
      writeOffline server
      answerNow server [ sessionOf "bia@example.com" ]
      comeBackWithNetwork server
      sees (text "bia@example.com")
      gone waiting
      untouched server

  it "the window stays open when the browser has no room for the entry" $
    onSite "/" accepting \server -> do
      sees (region Entries.title \> row "Aluguel")
      liftEffect fillStorage
      liftEffect (cutNetwork server)
      fillIn
      sees (adding \> alert)
      value (adding \> field "Descrição") "Cinema"
  where
  sessionOf email = "GET /session" := object "email" (Json.fromString email)

accepting :: Answers
accepting = bareHome <> [ "POST /transactions" := rent ]

refusing :: Answers
refusing = bareHome <> [ refuses "POST /transactions" 409 "month_closed" [] ]

waiting :: Place
waiting = region Words.title

adding :: Place
adding = dialog Entries.add

editing :: Place
editing = dialog Words.edit

-- | Writes an entry right after the network is gone.
writeOffline :: Server -> Aff Unit
writeOffline server = do
  sees (region Entries.title \> row "Aluguel")
  liftEffect (cutNetwork server)
  fillIn
  gone adding
  sees (waiting \> row "Cinema")

fillIn :: Aff Unit
fillIn = do
  click (button Entries.add)
  write "Cinema" (adding \> field "Descrição")
  write "45" (adding \> field "Valor")
  choose "Lazer" (adding \> field "Categoria")
  write "2026-04-20" (adding \> field "Data")
  click (adding \> button Forms.save)

comeBackWithNetwork :: Server -> Aff Unit
comeBackWithNetwork server = liftEffect (restoreNetwork server *> comeBack)
