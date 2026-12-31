-- | Where the money is, and where it will be: accounts, cards, transfers, installments,
-- | recurring entries and forecasts.
module Test.Flow.Money (spec) where

import Prelude

import Data.Foldable (for_)
import FinTrack.Words.Accounts as Accounts
import FinTrack.Words.Commitments as Words
import FinTrack.Words.Entries as Entries
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Forecast as Forecast
import FinTrack.Words.Forms as Forms
import FinTrack.Words.Home as Home
import Test.Json (edited, json, list)
import Test.Sample (accounts, commitments, contract, rent)
import Test.Sample as Sample
import Test.Site (Answers, accepts, alert, answerNow, button, choose, chosen, click, dialog, field, gone, has, onSite, received, receivedOnly, refuses, region, row, sees, text, untouched, value, write, (:=), (\>))
import Test.Spec (Spec, describe, it)

spec :: Spec Unit
spec = do
  describe "accounts" accountsPage
  describe "account of an entry" accountOfEntry
  describe "installments" installments
  describe "recurring entries" recurring

accountsPage :: Spec Unit
accountsPage = do
  it "shows what each one has, and names a removed one only in old transfers" $
    onSite "/contas" accounts \_ -> do
      let places = region Accounts.accounts
      has (places \> row "Banco") "Banco R$ 2.500,00 -R$ 100,00"
      gone (places \> row "Antiga")
      sees (region Accounts.transfers \> row "10/04/2026 Antiga")

  it "can start in debt" $
    onSite "/contas" (accounts <> [ "POST /accounts" := json """{ "id": "new" }""" ]) \server -> do
      click (button Accounts.add)
      write "Poupança" (dialog Accounts.add \> field "Nome")
      write "-1.234,5" (dialog Accounts.add \> field "Valor inicial")
      click (dialog Accounts.add \> button Forms.save)
      gone (dialog Accounts.add)
      receivedOnly server "POST /accounts"
        [ json """{ "name": "Poupança", "initial_cents": -123450 }""" ]

  it "keeps the days of a card" $
    onSite "/contas" (accounts <> [ accepts "PUT /accounts/card" ]) \server -> do
      click (button "Editar Cartão")
      write "7" (field "Dia do vencimento")
      click (button Forms.save)
      receivedOnly server "PUT /accounts/card"
        [ json """{ "name": "Cartão", "initial_cents": 0, "card": { "closing_day": 25, "due_day": 7 } }""" ]

  it "moves money only between two different accounts" $
    onSite "/contas" (accounts <> [ accepts "POST /transfers" ]) \server -> do
      let form = dialog Accounts.transfer
      click (button Accounts.transfer)
      write "30" (form \> field "Valor")
      choose "Banco" (form \> field "De")
      choose "Banco" (form \> field "Para")
      click (form \> button Forms.save)
      sees (form \> text (Fields.problem To))
      untouched server
      choose "Carteira" (form \> field "Para")
      click (form \> button Forms.save)
      gone form
      received server "POST /transfers" $
        json """{ "from": "bank", "to": "wallet", "amount_cents": 3000 }"""

  it "corrects a transfer, even of a removed account" $
    onSite "/contas" (accounts <> [ accepts "PUT /transfers/t1" ]) \server -> do
      let form = dialog Accounts.editTransfer
      click (region Accounts.transfers \> button "Editar")
      chosen (form \> field "De") "Antiga (excluída)"
      value (form \> field "Valor") "50,00"
      write "45" (form \> field "Valor")
      click (form \> button Forms.save)
      gone form
      receivedOnly server "PUT /transfers/t1"
        [ json
            """{ "from": "old", "to": "wallet", "amount_cents": 4500,
                 "date": "2026-04-10", "note": "saque" }"""
        ]

  it "tells how each statement is, and pays the one that is due" $
    onSite "/contas" (accounts <> [ accepts "POST /transfers" ]) \server -> do
      has (row "05/03/2026") Accounts.paid
      has (row "05/04/2026") "FechadaFalta R$ 300,00"
      has (row "05/05/2026") Accounts.open
      has (row "05/06/2026") Accounts.next
      click (button "Pagar")
      click (button Forms.save)
      received server "POST /transfers" $
        json """{ "from": "bank", "to": "card", "amount_cents": 30000 }"""

  it "counts a scheduled payment, and offers to pay what is owed from before" $
    onSite "/contas" (accounts <> statement """{ "scheduled_cents": 5000, "carried_cents": 7000, "payable_cents": 37000 }""")
      \_ -> do
        has (row "05/04/2026") "R$ 50,00 agendados"
        has (row "05/04/2026") "Mais R$ 70,00 de antes destas faturas"
        click (button "Pagar")
        value (field "Valor") "370,00"

  it "offers nothing to pay when all of it is scheduled" $
    onSite "/contas"
      (accounts <> statement """{ "remaining_cents": 0, "scheduled_cents": 35000, "payable_cents": 0 }""")
      \_ -> do
        has (row "05/04/2026") Accounts.scheduled
        gone (button "Pagar")

  it "lists what is in a statement" $ onSite "/contas" accounts \_ -> do
    click (row "05/04/2026" \> button "Lançamentos")
    sees (dialog "Lançamentos" \> row "Aluguel")

accountOfEntry :: Spec Unit
accountOfEntry = do
  it "is kept when something else changes" $ onSite "/" inBank \server -> do
    click (button "Editar Aluguel,")
    value (dialog Entries.edit \> field "Conta") "bank"
    save server

  it "is kept even when the accounts cannot be read" $
    onSite "/" (inBank <> [ refuses "GET /accounts" 503 "" [] ]) \server -> do
      click (button "Editar Aluguel,")
      save server
  where
  inBank = accounts <>
    [ "GET /transactions?month=2026-04" := Sample.sheetWith [ edited """{ "account": "bank" }""" rent ]
    , accepts "PUT /transactions/rent"
    ]
  save server = do
    click (dialog Entries.edit \> button Forms.save)
    received server "PUT /transactions/rent" (json """{ "account": "bank" }""")

-- | One closed statement, with some changes.
statement :: String -> Answers
statement changes = [ "GET /accounts/card/statements" := list [ edited changes closed ] ]
  where
  closed = json
    """{ "closes_on": "2026-03-25", "due_on": "2026-04-05", "count": 2, "amount_cents": 35000,
         "remaining_cents": 30000, "payable_cents": 30000, "closed": true }"""

installments :: Spec Unit
installments = do
  it "tell what is left to pay" $ onSite "/compromissos" commitments \_ -> do
    for_ [ "1 de 3 pagas", "maio de 2026", "R$ 666,67" ] (has (row "Curso"))
    sees (text "Próximos 3 meses")

  it "split a purchase" $
    onSite "/compromissos" (commitments <> [ accepts "POST /installment-plans" ]) \server -> do
      let form = dialog Words.addPlan
      click (button Words.addPlan)
      write "Curso" (form \> field "Descrição")
      write "1000" (form \> field Words.totalAmount)
      write "3" (form \> field "Parcelas")
      click (form \> button Forms.save)
      gone form
      received server "POST /installment-plans" $ json
        """{ "description": "Curso", "amount_cents": 100000, "installments": 3, "date": "2026-04-01" }"""

  for_ changesOfPlan \{ action, title, request } ->
    it ("ask before: " <> action) $
      onSite "/compromissos" (commitments <> [ accepts request ]) \server -> do
        click (button (action <> " Curso"))
        untouched server
        click (dialog title \> button action)
        gone (dialog title)
        receivedOnly server request [ json "null" ]

  it "anticipate again only what was on the screen" $
    onSite "/compromissos" (commitments <> [ refuses anticipation 502 "service_unavailable" [] ])
      \server -> do
        let question = dialog Words.anticipateTitle
        click (button "Antecipar Curso")
        -- It was recorded, but the answer got lost.
        answerNow server [ "GET /installment-plans" := json (onePaidMore) ]
        click (question \> button Words.anticipate)
        sees (text "2 de 3 pagas")
        click (question \> button Words.anticipate)
        receivedOnly server anticipation [ json "null", json "null" ]

  it "say when there is nothing ahead" $
    onSite "/compromissos"
      (commitments <> [ refuses "POST /installment-plans/course/settle" 409 "nothing_ahead" [] ])
      \_ -> do
        click (button "Quitar Curso")
        click (dialog Words.settleTitle \> button Words.settle)
        has (dialog Words.settleTitle \> alert) "Não há parcela futura neste parcelamento."

  it "are part of the forecast" $ onSite "/compromissos" commitments \_ -> do
    let month = region Forecast.title \> row "abril de 2026"
    for_ [ "R$ 4.500,00", "R$ 5.000,00", "R$ 1.500,00" ] (has month)
  where
  anticipation = "POST /installment-plans/course/anticipate?remaining=2"
  changesOfPlan =
    [ { action: Words.anticipate, title: Words.anticipateTitle, request: anticipation }
    , { action: Words.settle, title: Words.settleTitle, request: "POST /installment-plans/course/settle" }
    , { action: Forms.delete, title: Words.deletePlanTitle, request: "DELETE /installment-plans/course" }
    ]
  onePaidMore =
    """{ "plans": [{ "id": "course", "description": "Curso", "category": "lazer", "total_cents": 100000,
           "count": 3, "paid_count": 2, "remaining_count": 1, "remaining_cents": 33334,
           "next_month": "2026-06", "next_amount_cents": 33334 }],
         "committed_cents": 33334, "committed_soon_cents": 33334, "soon_months": 3 }"""

recurring :: Spec Unit
recurring = do
  it "tell what every month has at least" $ onSite "/compromissos" commitments \_ -> do
    sees (text "R$ 4.880,00")
    has (row "Internet") "Dia 5"
    has (row "Internet") Words.never

  it "name the account of each one" $ onSite "/compromissos" onCard \_ -> do
    has (row "Internet") "Cartão"
    has (row "Curso") "Cartão"

  it "call no account removed when the accounts could not be read" $
    onSite "/compromissos" (onCard <> [ refuses "GET /accounts" 500 "internal" [] ]) \_ -> do
      sees (row "Curso")
      gone (text Accounts.unknown)

  it "create the entries of the month, and forget the result in another month" $
    onSite "/compromissos" (commitments <> [ applyingOne, applyingAll ]) \_ -> do
      click (button "Lançar Internet")
      sees (text (Words.applied 1))
      click (button Words.applyAll)
      sees (text (Words.applied 0))
      choose "março de 2026" (field Home.month)
      gone (text (Words.applied 0))

  it "explain why a closed month takes nothing" $
    onSite "/compromissos" (commitments <> [ refuses "POST /recurring/apply?month=2026-04" 409 "month_closed" [] ])
      \_ -> do
        click (button Words.applyAll)
        has alert "O mês está fechado."

  it "are changed" $
    onSite "/compromissos" (commitments <> [ accepts "PUT /recurring/internet" ]) \server -> do
      let form = dialog Words.editRecurring
      click (button "Editar Internet")
      value (form \> field "Descrição") "Internet"
      write "Fibra" (form \> field "Descrição")
      write "99,90" (form \> field "Valor")
      write "31" (form \> field "Dia do mês")
      click (form \> button Forms.save)
      gone form
      receivedOnly server "PUT /recurring/internet"
        [ json
            """{ "description": "Fibra", "category": "moradia", "direction": "saida",
                 "amount_cents": 9990, "note": "", "day": 31 }"""
        ]

  it "are deleted after a confirmation" $
    onSite "/compromissos" (commitments <> [ accepts "DELETE /recurring/internet" ]) \server -> do
      click (button "Excluir Internet")
      untouched server
      click (dialog Words.deleteRecurringTitle \> button Forms.delete)
      receivedOnly server "DELETE /recurring/internet" [ json "null" ]
  where
  applyingOne = "POST /recurring/internet/apply?month=2026-04" := json """{ "created": 1 }"""
  applyingAll = "POST /recurring/apply?month=2026-04" := json """{ "created": 0 }"""
  onCard = accounts <> commitments <>
    [ "GET /accounts" := Sample.answer "GET /accounts" contract.accounts
    , "GET /recurring" := json
        """[{ "id": "internet", "description": "Internet", "category": "moradia", "direction": "saida",
              "amount_cents": 12000, "note": "", "day": 5, "last_month": null, "account": "card" }]"""
    , "GET /installment-plans" := json
        """{ "plans": [{ "id": "course", "description": "Curso", "category": "lazer", "account": "card",
               "total_cents": 100000, "count": 3, "paid_count": 1, "remaining_count": 2,
               "remaining_cents": 66667, "next_month": "2026-05", "next_amount_cents": 33333 }],
             "committed_cents": 66667, "committed_soon_cents": 66667, "soon_months": 3 }"""
    ]
