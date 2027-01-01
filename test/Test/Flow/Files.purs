-- | What comes from a file, a camera or a link, and what is saved in one.
module Test.Flow.Files (spec) where

import Prelude

import Data.Array as Array
import Data.Foldable (for_)
import Effect.Class (liftEffect)
import FinTrack.Words.Accounts as Accounts
import FinTrack.Words.Batch as Batch
import FinTrack.Words.Coupons as Words
import FinTrack.Words.Files as Files
import FinTrack.Words.Forms as Forms
import FinTrack.Words.History as History
import FinTrack.Words.Prices as Prices
import FinTrack.Words.Receipts as Receipts
import FinTrack.Words.Remote as Remote
import FinTrack.Words.Settings as Settings
import FinTrack.Words.Shopping as Shopping
import Test.Json (edited, json, list)
import Test.Sample (accounts, bareHome, coupons, history, home, homeWith, rent)
import Test.Sample as Sample
import Test.Site (Answers, eventually, accepts, alert, answerNow, attach, attachChanged, attribute, button, checkbox, choose, chosen, click, dialog, field, giveUpOnFile, gone, has, isDisabled, isEnabled, isInvalid, isMarked, isUnmarked, link, namesOf, onSite, received, receivedOnly, refuses, region, row, savedFiles, sees, sentTo, showCodes, text, untouched, value, write, (:=), (\>))
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual, shouldReturn)

spec :: Spec Unit
spec = do
  describe "review of a file" reviewing
  describe "receipt" receipts
  describe "fiscal coupon" couponsSpec
  describe "prices" prices
  describe "history" historySpec
  describe "categories" categories
  describe "backup" backup

reviewing :: Spec Unit
reviewing = do
  it "leaves out what is repeated or closed, and records the rest" $
    onSite "/" (home <> [ accepts "POST /transactions/batch" ]) \server -> do
      open
      isDisabled (review \> checkbox "Importar ANTIGO")
      isUnmarked (review \> checkbox "Importar HORTIFRUTI")
      isMarked (review \> checkbox "Importar PIX JOANA, 10/03/2026")
      sees (review \> text (Batch.repeats "Feira"))
      click (review \> button (Batch.save 2))
      gone review
      receivedOnly server "POST /transactions/batch"
        [ json
            """{ "entries": [
              { "description": "PIX JOANA", "category": "lazer", "direction": "saida",
                "amount_cents": 1000, "date": "2026-03-10", "note": "" },
              { "description": "PIX JOANA", "category": "lazer", "direction": "saida",
                "amount_cents": 1000, "date": "2026-03-11", "note": "obs · Conta no arquivo: Nubank" } ] }"""
        ]

  it "gives a category to every line with the same description" $
    onSite "/" (home <> [ accepts "POST /transactions/batch" ]) \server -> do
      open
      choose "Moradia" (review \> field "Categoria de PIX JOANA, 10/03/2026")
      click (review \> checkbox "Importar HORTIFRUTI")
      click (review \> button (Batch.save 3))
      received server "POST /transactions/batch" $ json
        """{ "entries": [{ "category": "moradia" }, { "category": "moradia" }, { "category": "lazer" }] }"""

  it "gives an account to all, or keeps the ones of the file" $
    onSite "/" (accounts <> inBank <> [ refuses "POST /transactions/batch" 409 "month_closed" [] ])
      \server -> do
        open
        let account = review \> field Accounts.ofStatement
        chosen account Accounts.fromFile
        click (review \> button (Batch.save 2))
        has (review \> alert) "O mês está fechado."
        choose Accounts.none account
        click (review \> button (Batch.save 2))
        choose "Carteira" account
        click (review \> button (Batch.save 2))
        for_ [ """[{ "account": "bank" }, {}]""", """[{}, {}]""", """[{ "account": "wallet" }, { "account": "wallet" }]""" ]
          \expected -> received server "POST /transactions/batch" (json ("""{ "entries": """ <> expected <> "}"))
        keys <- map _.key <<< Array.filter ((_ == "/transactions/batch") <<< _.path) <$> sentTo server
        Array.length (Array.nub keys) `shouldEqual` 1

  it "creates an account that only the file knows, for every entry that names it" $
    onSite "/" (home <> [ "POST /accounts" := json """{ "id": "nubank" }""", accepts "POST /transactions/batch" ])
      \server -> do
        open
        click (review \> button (Batch.createAccount "Nubank"))
        gone (review \> button (Batch.createAccount "Nubank"))
        click (review \> button (Batch.save 2))
        received server "POST /accounts" (json """{ "name": "Nubank", "initial_cents": 0 }""")
        received server "POST /transactions/batch"
          (json """{ "entries": [{}, { "account": "nubank", "note": "obs" }] }""")

  it "marks every line, never one of a closed month" $ onSite "/" home \_ -> do
    open
    click (review \> checkbox Batch.all)
    sees (review \> text (Batch.count 3 4))
    click (review \> checkbox Batch.all)
    isDisabled (review \> button (Batch.save 0))

  it "shows a long file little by little, and records all of it" $
    onSite "/" (bareHome <> [ "POST /transactions/review" := entriesOf (Array.replicate 105 coffee) ]) \_ -> do
      open
      lines <- namesOf (review \> field "Categoria de ")
      Array.length lines `shouldEqual` 100
      isEnabled (review \> button (Batch.save 105))
      click (review \> button (Batch.more 5))
      every <- namesOf (review \> field "Categoria de ")
      Array.length every `shouldEqual` 105
  where
  review = dialog Batch.reviewTitle
  open = do
    click (button Batch.importFile)
    attach [ "banco.csv" ] (field Files.file)
    click (button Batch.review)
    sees review
  entriesOf = Sample.object "entries" <<< list
  coffee = json
    """{ "description": "CAFE", "category": "lazer", "direction": "saida", "amount_cents": 1000,
         "date": "2026-03-10", "note": "", "closed": false }"""

  inBank :: Answers
  inBank =
    [ "POST /transactions/review" := entriesOf
        [ edited """{ "account": "bank" }""" coffee, edited """{ "date": "2026-03-11" }""" coffee ]
    ]

receipts :: Spec Unit
receipts = do
  it "is attached as it is when it is a PDF" $
    onSite "/" (bareHome <> [ accepts "PUT /transactions/rent/receipt" ]) \server -> do
      click (button "Comprovante de Aluguel,")
      attach [ "nota.pdf" ] (receipt \> field Files.file)
      click (receipt \> button Files.send)
      gone receipt
      receivedOnly server "PUT /transactions/rent/receipt" [ json "\"nota.pdf\"" ]

  it "opens in another tab" $ onSite "/" proved \_ -> do
    attribute "href" (link "Ver comprovante de Aluguel,") "/api/transactions/rent/receipt"
    attribute "target" (link "Ver comprovante de Aluguel,") "_blank"

  it "is removed only after a confirmation" $
    onSite "/" (proved <> [ accepts "DELETE /transactions/rent/receipt" ]) \server -> do
      click (button "Comprovante de Aluguel,")
      click (receipt \> button Receipts.remove)
      sees (text Receipts.removeQuestion)
      untouched server

  for_ refusals \{ status, code, fields, message } ->
    it ("tells why it was refused: " <> code) $
      onSite "/" (bareHome <> [ refuses "PUT /transactions/rent/receipt" status code fields ]) \_ -> do
        click (button "Comprovante de Aluguel,")
        attach [ "nota.pdf" ] (receipt \> field Files.file)
        click (receipt \> button Files.send)
        has (receipt \> alert) message
  where
  receipt = dialog Receipts.title
  proved = homeWith [ edited """{ "has_receipt": true }""" rent ]
  refusals =
    [ { status: 422, code: "invalid_value", fields: [ "receipt" ], message: Receipts.refused }
    , { status: 409, code: "receipts_full", fields: [], message: "Os comprovantes já ocupam os 20 MB" }
    ]

couponsSpec :: Spec Unit
couponsSpec = do
  it "goes to the expense that the statement already brought" $
    onSite "/" (coupons <> [ accepts "PUT /transactions/rent/coupon" ]) \server -> do
      readLink
      sees (review \> text Words.similarNote)
      gone (review \> field "Valor")
      click (review \> text (Words.items 2))
      sees (review \> row "Banana 0,558 KG")
      click (review \> button Words.save)
      gone review
      receivedOnly server "PUT /transactions/rent/coupon"
        [ Sample.answer "GET /transactions/rent/coupon" Sample.contract.coupons ]

  it "becomes a new expense, whose items alone are sent again after a failure" $
    onSite "/" (coupons <> [ "POST /transactions" := rent, refuses "PUT /transactions/rent/coupon" 500 "" [] ])
      \server -> do
        readLink
        choose Words.newEntry (review \> field "Lançamento")
        value (review \> field "Valor") "33,20"
        click (review \> button Words.save)
        sees (review \> text Words.itemsLeft)
        gone (review \> field "Valor")
        answerNow server [ accepts "PUT /transactions/rent/coupon" ]
        click (review \> button Words.save)
        gone review
        created <- Array.filter ((_ == "POST /transactions") <<< requestOf) <$> sentTo server
        Array.length created `shouldEqual` 1

  it "is never recorded twice" $ onSite "/" (coupons <> matching recorded) \_ -> do
    readLink
    sees (review \> text (Words.recorded "Aluguel" "06/04/2026"))
    gone (review \> button Words.save)

  it "comes from a file when the tax office does not show it" $
    onSite "/" (coupons <> [ refuses "POST /coupons/link" 502 "tax_office_unavailable" [], "POST /coupons/file" := coupon ])
      \_ -> do
        readLink
        has (reader \> alert) "O site da Sefaz não mostrou o cupom."
        attribute "href" (reader \> link Words.openLink) address
        attach [ "cupom.html" ] (reader \> field Files.file)
        click (reader \> button Files.send)
        sees review

  it "never opens a link that is not of a coupon" $
    onSite "/" (coupons <> [ refuses "POST /coupons/link" 422 "invalid_coupon_link" [] ]) \_ -> do
      readLink
      has (reader \> alert) "O link não é o de um cupom fiscal."
      gone (reader \> link "")

  it "is found by the camera, which closes afterwards" $ onSite "/" coupons \server -> do
    camera <- liftEffect (showCodes [ "", "000201 payment", address ])
    click (button Words.title)
    click (reader \> button Words.openCamera)
    sees review
    receivedOnly server "POST /coupons/link" [ json ("""{ "link": """ <> show address <> "}") ]
    eventually "a closed camera" ((_ == 1) <$> camera.closings)

  it "closes the camera when the person leaves" $ onSite "/" coupons \_ -> do
    camera <- liftEffect (showCodes [])
    click (button Words.title)
    click (reader \> button Words.openCamera)
    click (reader \> button Words.closeCamera)
    sees (reader \> button Words.openCamera)
    eventually "a closed camera" ((_ == 1) <$> camera.closings)

  it "shows its items on the entry, and can be removed" $
    onSite "/" (coupons <> withCoupon <> [ accepts "DELETE /transactions/rent/coupon" ]) \server -> do
      click (button "Ver itens de Aluguel")
      sees (row "Café 500g")
      click (button Words.remove)
      click (dialog Words.remove \> button Words.remove)
      receivedOnly server "DELETE /transactions/rent/coupon" [ json "null" ]
  where
  address = "https://www.fazenda.sp.gov.br/qrcode?p=synthetic"
  coupon = Sample.answer "POST /coupons/link" Sample.contract.coupons
  reader = dialog Words.title
  review = dialog (Words.titleOf "Mercado Azul")
  requestOf { method, path } = method <> " " <> path
  readLink = do
    click (button Words.title)
    write address (reader \> field "Link do QR code")
    click (reader \> button Words.read)
  recorded = Sample.object "recorded" rent
  matching found =
    [ "GET /transactions/coupon-matches?key=11111111111111111111111111111111111111111111&total_cents=3320&date=2026-04-15"
        := edited """{ "similar": [] }""" found
    ]
  withCoupon = homeWith [ edited """{ "has_coupon": true }""" rent ]

prices :: Spec Unit
prices = do
  it "tell the inflation of the person and the cheapest store" $ onSite "/precos" coupons \_ -> do
    let products = region Prices.products
    has (products \> row "Café 500g") "+30%"
    has (products \> row "Café 500g") "Mercado Verde"

  it "tell the inflation beside the official one, and who weighs the most" $
    onSite "/precos" coupons \server -> do
      let inflation = region Prices.inflation
      has inflation "+8%"
      has inflation "Pelo IPCA, contado até março de 2026, ela custaria R$ 100,38."
      has (inflation \> row "Café 500g") "+ R$ 12,00"
      gone (inflation \> row "Arroz")
      receivedOnly server "POST /transactions/inflation"
        [ json """{ "index": [ { "month": "2026-02", "change_bp": 70 }, { "month": "2026-03", "change_bp": -32 } ] }""" ]

  it "tell the inflation without the official one" $
    onSite "/precos" (coupons <> [ refuses "GET /coupons/official-inflation" 404 "not_found" [] ]) \server ->
      received server "POST /transactions/inflation" (json """{ "index": [] }""")

  it "tell that the purchases are still too few" $
    onSite "/precos" (coupons <> [ "POST /transactions/inflation" := few ]) \_ ->
      sees (text (Prices.fewProducts { count: 2, needed: 5, days: 28 }))

  it "tell where the shopping list costs less" $ onSite "/precos" coupons \server -> do
    let shopping = region Shopping.title
    sees (shopping \> text Shopping.explanation)
    click (button (Shopping.addProduct <> " Café 500g"))
    let adding = dialog Shopping.add
    write "0" (adding \> field "Quantidade")
    click (adding \> button Shopping.add)
    isInvalid (adding \> field "Quantidade")
    write "2" (adding \> field "Quantidade")
    click (adding \> button Shopping.add)
    gone adding
    received server "POST /transactions/shopping"
      (json """{ "items": [ { "description": "Café 500g", "unit": "UN", "quantity_e4": 20000 } ], "trip_cost_cents": 1000 }""")
    has shopping "Mais barato em Mercado Azul e Mercado Verde: R$ 94,00"
    has shopping "Indo só a Mercado Azul, sai por R$ 108,00."
    has shopping (Shopping.missing [ "Queijo" ])
    has shopping (Shopping.unknown [ "Chá" ])
    has (shopping \> row "Café 500g") "10/02/2026"
    click (shopping \> button Shopping.changeTripCost)
    write "0" (dialog Shopping.changeTripCost \> field "Custo de cada ida")
    click (dialog Shopping.changeTripCost \> button Forms.save)
    received server "POST /transactions/shopping" (json """{ "trip_cost_cents": 0 }""")
    click (shopping \> button (Shopping.remove <> " Café 500g"))
    sees (shopping \> text Shopping.explanation)

  it "tell what is missing" $
    onSite "/precos" [ "GET /transactions/prices" := nothing ] \_ -> sees (text Prices.empty)
  where
  few = json """{ "count": 2, "needed": 5, "needed_days": 28, "basket": null, "products": [] }"""
  nothing = json
    """{ "basket": { "count": 0, "before_cents": 0, "now_cents": 0, "change_bp": 0 }, "products": [] }"""

historySpec :: Spec Unit
historySpec = do
  it "compares the months, and the years once there are two" $ onSite "/historico" history \server -> do
    has (region History.months \> row "fevereiro de 2026") "30%"
    has (region History.spendingByMonth \> row "Lazer") "R$ 1.500,00 —"
    gone (region History.years)
    sees (region History.months)
    answerNow server [ "GET /archives" := edited twoYears known, accepts "DELETE /archives/file" ]
    click (button "Remover banco.xlsx")
    click (dialog History.deleteTitle \> button History.remove)
    has (region History.years \> row "2025 12") "R$ 750,00"

  it "removes an imported file, never a closed month" $ onSite "/historico" history \_ -> do
    sees (button "Remover banco.xlsx")
    buttons <- namesOf (button "Remover ")
    buttons `shouldEqual` [ "Remover banco.xlsx" ]

  it "is cleared after a confirmation" $
    onSite "/historico" (history <> [ accepts "DELETE /archives" ]) \server -> do
      click (button History.clear)
      untouched server
      answerNow server [ "GET /archives" := edited """{ "archives": [], "months": [], "years": [], "spending": [], "count": 0 }""" known ]
      click (button History.clearConfirm)
      sees (text History.empty)

  it "receives several files at once" $
    onSite "/historico" (history <> [ accepts "POST /archives" ]) \server -> do
      click (button Files.importSheet)
      attach [ "a.xlsx", "b.xls", "c.csv" ] (field Files.file)
      click (button Files.send)
      receivedOnly server "POST /archives" [ json """["a.xlsx", "b.xls", "c.csv"]""" ]

  it "is saved as a report, or says why not" $
    onSite "/historico" (history <> [ "GET /reports/history" := json "null" ]) \server -> do
      click (button Files.report)
      isEnabled (button Files.report)
      liftEffect savedFiles `shouldReturn` [ History.reportName ]
      answerNow server [ refuses "GET /reports/history" 503 "unavailable" [] ]
      click (button Files.report)
      has alert "O serviço está ocupado."
      liftEffect savedFiles `shouldReturn` [ History.reportName ]
  where
  known = Sample.answer "GET /archives" Sample.contract.history
  twoYears =
    """{ "years": [
          { "year": 2025, "month_count": 12, "monthly_income_cents": 250000, "monthly_expense_cents": 75000,
            "summary": { "income_cents": 500000, "expense_cents": 150000, "balance_cents": 350000, "spending_rate_bp": 3000 } },
          { "year": 2026, "month_count": 2, "monthly_income_cents": 250000, "monthly_expense_cents": 75000,
            "summary": { "income_cents": 500000, "expense_cents": 150000, "balance_cents": 350000, "spending_rate_bp": 3000 } } ] }"""

categories :: Spec Unit
categories = do
  it "are listed, and only the custom ones are removed" $
    onSite "/ajustes" [ withPet, accepts "DELETE /categories/custom-2" ] \server -> do
      sees (row "Moradia")
      gone (row "Antiga")
      gone (button "Remover Moradia")
      click (button "Remover Pet")
      answerNow server [ "GET /categories" := Sample.answer "GET /categories" Sample.contract.home ]
      click (dialog Settings.removeCategoryTitle \> button Settings.remove)
      gone (row "Pet")

  it "keep the window open when the name is taken" $
    onSite "/ajustes" (bareHome <> [ refuses "POST /categories" 409 "duplicate" [] ]) \server -> do
      click (button Settings.addCategory)
      write "Lazer" (dialog Settings.addCategory \> field "Nome")
      click (dialog Settings.addCategory \> button Forms.save)
      has (dialog Settings.addCategory \> alert) "Já existe um item igual."
      receivedOnly server "POST /categories" [ json """{ "label": "Lazer", "icon": "" }""" ]

  it "leave the entries of the open months to be cleared only after a confirmation" $
    onSite "/ajustes" (bareHome <> [ accepts "DELETE /transactions" ]) \server -> do
      click (button Settings.clear)
      untouched server
      click (button Settings.clearConfirm)
      receivedOnly server "DELETE /transactions" [ json "null" ]
  where
  withPet = "GET /categories" := json
    """[{ "id": "moradia", "label": "Moradia", "icon": "🏠", "removed": false },
        { "id": "custom-1", "label": "Antiga", "icon": "🏷️", "removed": true },
        { "id": "custom-2", "label": "Pet", "icon": "🐾", "removed": false }]"""

backup :: Spec Unit
backup = do
  it "replaces everything, and tells what was left out" $
    onSite "/ajustes" [ "PUT /backup" := json """{ "skipped_drafts": 2 }""" ] \server -> do
      restore [ "fintrack.edn" ]
      sees (text (Settings.restored 2))
      receivedOnly server "PUT /backup" [ json "\"fintrack.edn\"" ]

  it "refuses a file that is not one" $
    onSite "/ajustes" (bareHome <> [ refuses "PUT /backup" 422 "unreadable_backup" [] ]) \_ -> do
      restore [ "foto.png" ]
      has alert "O arquivo não é um backup do FinTrack."

  it "asks for the file again when it changed after it was chosen" $ onSite "/ajustes" [] \server -> do
    click (button Settings.restore)
    attachChanged "fintrack.edn" (field Files.file)
    click (button Settings.restoreConfirm)
    has (dialog Settings.restore \> alert) Remote.changedFile
    untouched server

  it "stays open when a person gives up on choosing a file" $ onSite "/ajustes" [] \_ -> do
    click (button Settings.restore)
    giveUpOnFile (field Files.file)
    sees (dialog Settings.restore)
    isDisabled (button Settings.restoreConfirm)
  where
  restore files = do
    click (button Settings.restore)
    attach files (field Files.file)
    click (button Settings.restoreConfirm)
