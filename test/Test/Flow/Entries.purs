-- | The entries of a month: reading, filtering, writing and deleting.
module Test.Flow.Entries (spec) where

import Prelude

import Data.Array as Array
import Data.Foldable (for_)
import Effect.Class (liftEffect)
import FinTrack.Words.Allowance as Allowance
import FinTrack.Words.Budgets as Budgets
import FinTrack.Words.Changes as Changes
import FinTrack.Words.Commitments as Commitments
import FinTrack.Words.Entries as Words
import FinTrack.Words.Files as Files
import FinTrack.Words.Forecast as Forecast
import FinTrack.Words.Forms as Forms
import FinTrack.Words.History as History
import FinTrack.Words.Home as Home
import FinTrack.Words.Remote as Remote
import Test.Json (edited, json)
import Test.Sample (allowanceRequest, bareHome, emptySheet, home, homeWith, rent, salary, sheet, sheetWith)
import Test.Sample as Sample
import Test.Site (Place, accepts, alert, answerNow, button, checkbox, choose, chosen, click, comeBackLater, dialog, field, focused, gone, has, hasNot, inTurn, isDisabled, isInvalid, isUnmarked, isValid, namesOf, onSite, option, received, receivedOnly, refuses, region, row, savedFiles, sees, sentTo, text, untouched, value, write, (:=), (\>))
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual, shouldReturn)

entries :: Place
entries = region Words.title

adding :: Place
adding = dialog Words.add

editing :: Place
editing = dialog Words.edit

editRent :: Place
editRent = button "Editar Aluguel,"

spec :: Spec Unit
spec = do
  describe "month" month
  describe "filter" filters
  describe "entry" writing
  describe "deleted entries" deleting
  describe "several entries" selecting
  describe "closing a month" closing
  describe "suggested category" suggesting

month :: Spec Unit
month = do
  it "shows the totals and the entries" $ onSite "/" bareHome \_ -> do
    let line = entries \> row "Aluguel"
    for_ [ "06/04/2026", "🏠 Moradia", "Saída", "− R$ 1.500,00" ] (has line)
    has (entries \> row "Salário") "1/3"
    has (region Home.spending) "Moradia"
    sees (text "R$ 3.500,00")
    sees (text "30%")

  it "puts the entries in the order that a person chooses" $ onSite "/" ordered \_ -> do
    listed [ salaryLine, rentLine, garageLine, cinemaLine ]
    choose "Mais recentes" (field Words.order)
    listed [ cinemaLine, rentLine, garageLine, salaryLine ]
    choose "Maior valor" (field Words.order)
    listed [ salaryLine, rentLine, garageLine, cinemaLine ]

  it "opens another month" $ onSite "/" bareHome \_ -> do
    choose "março de 2026" (field Home.month)
    sees (text Words.empty)
    sees (text Home.noSpending)
    sees (text Home.noIncome)

  it "does not offer changes in a closed month" $
    onSite "/" (bareHome <> [ "GET /transactions?month=2026-04" := edited """{ "closed": true }""" sheet ])
      \_ -> do
        sees (entries \> row "Aluguel")
        sees (text Home.closed)
        gone (button "Editar")
        gone (button "Excluir")
        gone (checkbox "")

  it "shows the number of a failed request, and recovers on retry" $
    onSite "/" (bareHome <> [ refuses "GET /months" 401 "unauthenticated" [] ]) \server -> do
      has alert "Sua sessão terminou"
      has alert "01a2a7c3-347e-7a42-9fc8-8a14e124e088"
      answerNow server [ "GET /months" := Sample.answer "GET /months" Sample.contract.home ]
      click (button Remote.retry)
      sees (entries \> row "Aluguel")

  it "keeps what is on the screen, and being typed, when a refresh fails" $
    onSite "/" bareHome \server -> do
      sees (entries \> row "Aluguel")
      click (button Words.add)
      write "Mercado" (adding \> field "Descrição")
      answerNow server [ refuses "GET /transactions?month=2026-04" 401 "unauthenticated" [] ]
      comeBackLater
      has alert "Sua sessão terminou"
      value (adding \> field "Descrição") "Mercado"
      sees (entries \> row "Aluguel")
      answerNow server [ "GET /transactions?month=2026-04" := sheet ]
      click (alert \> button Remote.retry)
      gone alert

  it "tells which expenses are close, and which are not recorded" $ onSite "/" home \_ -> do
    let upcoming = region Forecast.upcoming
    hasNot (upcoming \> row "Aluguel") Forecast.notRecorded
    has (upcoming \> row "Internet") Forecast.notRecorded

  it "tells how much can be spent today, with the account behind it" $ onSite "/" home \_ -> do
    let spendable = region Allowance.title
    has spendable "R$ 730,00"
    has spendable "Conta tudo o que vence até 04/05/2026, véspera de Salário (R$ 5.000,00)."
    has spendable "Aula particular, de 10/04/2026, ainda não foi lançado e ficou de fora."
    has (spendable \> row Allowance.reserved) "− R$ 150,00"
    has (spendable \> row "Internet") Forecast.notRecorded
    has (spendable \> row "Fatura · Cartão") "− R$ 1.700,00"
    has (spendable \> row "Pagamento de cartão · Cartão") "28/04/2026"
    choose "março de 2026" (field Home.month)
    gone spendable

  it "tells what is missing, and keeps it when a refresh fails" $
    onSite "/" (home <> [ allowanceRequest := short ]) \server -> do
      let spendable = region Allowance.title
      has spendable "Faltam R$ 20,00 em 02/05/2026"
      has spendable "Nenhum recebimento previsto até lá."
      answerNow server [ allowanceRequest := json "null" ]
      comeBackLater
      sees spendable

  it "compares the month with the one before" $ onSite "/" home \_ -> do
    let panel = region Changes.title
    has panel "R$ 100,00 a mais que em março de 2026. Os dois meses contam só até o dia 15."
    has (panel \> row "Moradia") "+ R$ 200,00"
    has (panel \> row "Lazer") "− R$ 100,00"

  it "shows a budget only while it is under pressure" $ onSite "/" bareHome \_ -> do
    has (region Budgets.pressure) "Moradia"
    hasNot (region Budgets.pressure) "Lazer"
    choose "março de 2026" (field Home.month)
    sees (text Home.noSpending)
    gone (region Budgets.pressure)

  it "is saved as a report" $
    onSite "/" (bareHome <> [ "GET /reports/months/2026-04" := json "null" ]) \_ -> do
      click (button Files.report)
      sees (button Files.report)
      liftEffect savedFiles `shouldReturn` [ "fintrack-2026-04.pdf" ]
  where
  short = edited """{ "amount_cents": 0, "missing_cents": 2000, "income": null, "late": [] }"""
    (Sample.answer allowanceRequest Sample.contract.home)
  salaryLine = "Salário, 05/04/2026"
  rentLine = "Aluguel, 06/04/2026"
  garageLine = "Aluguel da vaga, 06/04/2026"
  cinemaLine = "Cinema, 20/04/2026"
  ordered = homeWith
    [ salary
    , rent
    , edited """{ "id": "rent-2", "description": "Aluguel da vaga" }""" rent
    , edited """{ "id": "cinema", "description": "Cinema", "amount_cents": 4500, "date": "2026-04-20" }""" rent
    ]
  listed expected = do
    sees (checkbox Words.markAll)
    boxes <- Array.drop 1 <$> namesOf (entries \> checkbox "Marcar ")
    boxes `shouldEqual` map (append "Marcar ") expected

filters :: Spec Unit
filters = do
  it "asks the services, and says when nothing matches" $
    onSite "/" (bareHome <> [ "GET /transactions?month=2026-04&category=lazer" := sheetWith [] ]) \_ -> do
      choose "Lazer" (entries \> field "Categoria")
      sees (text Words.noMatch)
      click (button Words.clearFilter)
      sees (entries \> row "Aluguel")

  it "opens the entries of a category from the summary" $
    onSite "/" (bareHome <> [ "GET /transactions?month=2026-04&category=moradia&direction=saida" := sheetWith [ rent ] ])
      \_ -> do
        click (region Home.spending \> button "Moradia")
        gone (entries \> row "Salário")
        focused entries
        value (entries \> field "Categoria") "moradia"

  it "waits for a whole year" $
    onSite "/" (bareHome <> [ "GET /transactions?month=2026-04&from=2026-04-06" := sheetWith [ rent ] ])
      \server -> do
        -- What the browser reports while a person types 2026.
        for_ [ "0002-04-06", "0020-04-06", "0202-04-06" ] \typed ->
          write typed (field Words.from)
        sees (entries \> row "Salário")
        write "2026-04-06" (field Words.from)
        gone (entries \> row "Salário")
        requests <- sentTo server
        Array.length (Array.filter (isFiltered <<< _.path) requests) `shouldEqual` 1

  it "searches every month, only with a filter" $
    onSite "/" (bareHome <> [ "GET /transactions?month=2026-04&search=alu" := sheet ]) \_ -> do
      sees (field Words.search)
      gone (button Words.everyMonth)
      write "alu" (field Words.search)
      click (button Words.everyMonth)
      has (dialog Words.found) "R$ 4.500,00"
      has (dialog Words.found \> row "06/03/2026") "com multa"
      click (dialog Words.found \> button "Abrir o mês de Aluguel, 06/03/2026")
      gone (dialog Words.found)
      chosen (field Home.month) "março de 2026"
  where
  isFiltered path = path == "/transactions?month=2026-04&from=2026-04-06"

writing :: Spec Unit
writing = do
  it "is created in cents, and opens its month" $
    onSite "/" (bareHome <> [ "POST /transactions" := rent ]) \server -> do
      click (button Words.add)
      write "Cinema" (adding \> field "Descrição")
      write "1.045,5" (adding \> field "Valor")
      choose "Lazer" (adding \> field "Categoria")
      write "2026-03-20" (adding \> field "Data")
      click (adding \> button Forms.save)
      gone adding
      sees (text Words.empty)
      receivedOnly server "POST /transactions"
        [ json
            """{ "description": "Cinema", "category": "lazer", "direction": "saida",
                 "amount_cents": 104550, "date": "2026-03-20", "note": "" }"""
        ]

  it "comes in when the category is only for income, until the person says otherwise" $
    onSite "/" bareHome \_ -> do
      click (button Words.add)
      let category = adding \> field "Categoria"
      let direction = adding \> field "Tipo"
      choose "Salário" category
      value direction "entrada"
      choose "Lazer" category
      value direction "saida"
      choose "Entrada" direction
      choose "Moradia" category
      value direction "entrada"

  it "is sent again with the same key after a failure" $
    onSite "/" (bareHome <> [ refuses "POST /transactions" 502 "service_unavailable" [] ]) \server -> do
      click (button Words.add)
      write "Cinema" (adding \> field "Descrição")
      write "45" (adding \> field "Valor")
      click (adding \> button Forms.save)
      sees (adding \> alert)
      answerNow server [ "POST /transactions" := rent ]
      click (adding \> button Forms.save)
      gone adding
      keys <- map _.key <<< Array.filter ((_ == "POST") <<< _.method) <$> sentTo server
      Array.length keys `shouldEqual` 2
      Array.length (Array.nub keys) `shouldEqual` 1

  it "gives the focus back to the button when a person gives up" $ onSite "/" bareHome \server -> do
    click (button Words.add)
    click (adding \> button Forms.cancel)
    gone adding
    focused (button Words.add)
    untouched server

  it "offers no removed category, unless the entry already has it" $
    onSite "/" (homeWith [ edited """{ "category": "custom-1" }""" rent ]) \_ -> do
      click (button Words.add)
      sees (adding \> option "Lazer")
      gone (adding \> option "Antiga")
      click (adding \> button Forms.cancel)
      click editRent
      chosen (editing \> field "Categoria") "🏷️ Antiga (excluída)"

  it "can be the start of another one" $
    onSite "/" (bareHome <> [ "POST /transactions" := rent ]) \server -> do
      click editRent
      click (editing \> button Words.copy)
      focused (adding \> field "Data")
      gone (adding \> button Words.copy)
      write "2026-05-06" (adding \> field "Data")
      click (adding \> button Forms.save)
      gone adding
      received server "POST /transactions" $ json
        """{ "description": "Aluguel", "amount_cents": 150000, "date": "2026-05-06", "note": "casa" }"""

  it "repeats every month what the person was typing" $
    onSite "/" (bareHome <> [ accepts "POST /recurring" ]) \server -> do
      click editRent
      write "mil" (editing \> field "Valor")
      click (editing \> button Commitments.repeat)
      isInvalid (editing \> field "Valor")
      write "1.600,00" (editing \> field "Valor")
      write "2026-04-09" (editing \> field "Data")
      click (editing \> button Commitments.repeat)
      let form = dialog Commitments.addRecurring
      value (form \> field "Dia do mês") "9"
      click (form \> button Forms.save)
      gone form
      received server "POST /recurring" $ json
        """{ "description": "Aluguel", "amount_cents": 160000, "day": 9, "source": "rent" }"""

  it "marks what is wrong, before and after asking the services" $
    onSite "/" (bareHome <> [ refuses "PUT /transactions/rent" 422 "invalid_value" [ "date" ] ])
      \server -> do
        click editRent
        let amount = editing \> field "Valor"
        value amount "1.500,00"
        write "mil" amount
        click (editing \> button Forms.save)
        isInvalid amount
        untouched server
        write "10" amount
        click (editing \> button Forms.save)
        has (editing \> alert) "Confira os campos marcados."
        isInvalid (editing \> field "Data")
        isValid amount

deleting :: Spec Unit
deleting = do
  it "are only deleted after a confirmation, and come back" $
    onSite "/" (bareHome <> [ accepts "POST /transactions/delete", restoring ]) \server -> do
      click (button "Excluir Aluguel,")
      sees question
      untouched server
      answerNow server [ "GET /transactions?month=2026-04" := edited april emptySheet ]
      click (question \> button Forms.delete)
      gone question
      sees (text (Words.deleted "Aluguel"))
      sees (text Words.empty)
      click (button Words.undo)
      has alert "O mês está fechado."
      answerNow server [ "GET /transactions?month=2026-04" := sheet ]
      click (button Words.undo)
      sees (button "Excluir Aluguel,")
      gone (button Words.undo)
      receivedOnly server "POST /transactions/delete" [ json """{ "ids": ["rent"] }""" ]

  it "come back even when their month went away with them" $
    onSite "/" (bareHome <> onlyInMarch) \server -> do
      choose "março de 2026" (field Home.month)
      click (button "Excluir Cinema,")
      answerNow server [ "GET /months" := json """{ "current": "2026-04", "months": ["2026-04"] }""" ]
      click (question \> button Forms.delete)
      sees (button "Excluir Aluguel,")
      answerNow server [ "GET /months" := Sample.answer "GET /months" Sample.contract.home ]
      click (button Words.undo)
      sees (button "Excluir Cinema,")
      gone (button Words.undo)
  where
  question = dialog Words.deleteTitle
  april = """{ "month": "2026-04" }"""
  restoring = inTurn "POST /transactions/restore"
    [ refuses "" 409 "month_closed" [], accepts "" ]
  onlyInMarch =
    [ "GET /transactions?month=2026-03" :=
        edited """{ "month": "2026-03" }""" (sheetWith [ cinema ])
    , accepts "POST /transactions/delete"
    , accepts "POST /transactions/restore"
    ]
  cinema = edited """{ "id": "cinema", "description": "Cinema", "date": "2026-03-10" }""" rent

selecting :: Spec Unit
selecting = do
  it "move to a category together" $
    onSite "/" (bareHome <> [ accepts "POST /transactions/category" ]) \server -> do
      click (checkbox Words.markAll)
      sees (text (Words.marked 2))
      click (checkbox "Marcar Salário")
      isDisabled (button Words.move)
      choose "Lazer" (field Words.moveTo)
      click (button Words.move)
      gone (button Words.move)
      receivedOnly server "POST /transactions/category"
        [ json """{ "ids": ["rent"], "category": "lazer" }""" ]

  it "move to an account together" $
    onSite "/" (Sample.accounts <> [ accepts "POST /transactions/account" ]) \server -> do
      click (checkbox Words.markAll)
      choose "Carteira" (field Words.moveTo)
      click (button Words.move)
      receivedOnly server "POST /transactions/account"
        [ json """{ "ids": ["salary", "rent"], "account": "wallet" }""" ]

  it "forget a failure once other entries are marked" $
    onSite "/" (bareHome <> [ refuses "POST /transactions/category" 502 "" [] ]) \_ -> do
      click (checkbox Words.markAll)
      choose "Lazer" (field Words.moveTo)
      click (button Words.move)
      sees alert
      click (button Words.unmark)
      click (checkbox Words.markAll)
      sees (text (Words.marked 2))
      gone alert

  it "are the ones that the question counted, even when the list changes behind it" $
    onSite "/" (bareHome <> [ refuses "POST /transactions/delete" 502 "" [] ]) \server -> do
      click (checkbox Words.markAll)
      click (button Words.deleteMarked)
      -- Removed from another device.
      answerNow server [ "GET /transactions?month=2026-04" := sheetWith [ rent ] ]
      click (question \> button Forms.delete)
      sees (text (Words.marked 1))
      has question (Words.deleteManyQuestion 2)
      click (question \> button Forms.delete)
      let both = json """{ "ids": ["salary", "rent"] }"""
      receivedOnly server "POST /transactions/delete" [ both, both ]

  it "are deleted and come back together" $
    onSite "/" (bareHome <> [ accepts "POST /transactions/delete", accepts "POST /transactions/restore" ])
      \server -> do
        click (checkbox Words.markAll)
        click (button Words.deleteMarked)
        answerNow server [ "GET /transactions?month=2026-04" := sheetWith [] ]
        click (question \> button Forms.delete)
        sees (text (Words.deletedMany 2))
        answerNow server [ "GET /transactions?month=2026-04" := sheet ]
        click (button Words.undo)
        isUnmarked (checkbox Words.markAll)
        receivedOnly server "POST /transactions/restore" [ json """{ "ids": ["salary", "rent"] }""" ]
  where
  question = dialog Words.deleteTitle

closing :: Spec Unit
closing = do
  it "leaves only its opening" $
    onSite "/" (bareHome <> [ accepts "POST /months/2026-04/close" ]) \server -> do
      click (button History.close)
      untouched server
      answerNow server [ "GET /transactions?month=2026-04" := edited """{ "closed": true }""" sheet ]
      click (question \> button History.close)
      sees (button History.reopen)
      gone (button "Editar")

  it "says why it cannot be done" $
    onSite "/" (bareHome <> [ refuses "POST /months/2026-04/close" 409 "month_empty" [] ]) \_ -> do
      click (button History.close)
      click (question \> button History.close)
      has (question \> alert) "O mês não tem lançamentos."
  where
  question = dialog History.close

suggesting :: Spec Unit
suggesting = do
  it "comes from the description" $ onSite "/" home \_ -> do
    click (button Words.add)
    write "Cinema" (adding \> field "Descrição")
    value (adding \> field "Categoria") "lazer"
    sees (adding \> text Words.suggested)
    choose "Moradia" (adding \> field "Categoria")
    gone (adding \> text Words.suggested)

  it "leaves what the person chose" $ onSite "/" home \server -> do
    click (button Words.add)
    choose "Moradia" (adding \> field "Categoria")
    write "Cinema" (adding \> field "Descrição")
    value (adding \> field "Categoria") "moradia"
    requests <- sentTo server
    Array.any ((_ == "/categories/suggestion?description=Cinema") <<< _.path) requests
      `shouldEqual` false

  it "changes nothing when the services fail" $ onSite "/" bareHome \server -> do
    click (button Words.add)
    write "Xyz" (adding \> field "Descrição")
    received server "GET /categories/suggestion?description=Xyz" (json "null")
    value (adding \> field "Categoria") "moradia"
    gone (adding \> text Words.suggested)
