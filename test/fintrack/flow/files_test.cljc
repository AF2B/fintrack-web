(ns fintrack.flow.files-test
  "What comes from a file, a camera or a link, and what is saved in one."
  (:require
   [clojure.test :refer [deftest is testing]]
   [fintrack.testing.sample :as sample]
   [fintrack.testing.site :as site]))

(def ^:private save (site/button "Salvar"))
(def ^:private send-files (site/button "Enviar"))
(def ^:private file (site/field "Arquivo"))

;; The review of a file.

(def ^:private reviewing "POST /transactions/review")
(def ^:private batch "POST /transactions/batch")
(def ^:private review (site/dialog "Conferir lançamentos"))

(defn- open-review!
  [shown]
  (site/click! shown (site/button "Importar extrato"))
  (site/attach! shown file ["banco.csv"])
  (site/click! shown (site/button "Conferir"))
  (site/sees shown review))

(defn- record-all
  [howmany]
  (site/in review (site/button (str "Gravar " howmany " lançamentos"))))

(defn- line
  [called]
  (site/in review (site/checkbox (str "Importar " called))))

(deftest what-is-repeated-or-closed-is-left-out
  (let [shown (site/open "/" (merge sample/home (site/accepts batch)))]
    (open-review! shown)
    (site/disabled shown (line "ANTIGO"))
    (site/value shown (line "HORTIFRUTI") false)
    (site/value shown (line "PIX JOANA, 10/03/2026") true)
    (site/sees shown (site/in review (site/text "Já lançado: Feira")))
    (site/click! shown (record-all 2))
    (site/gone shown review)
    (let [joana {:description  "PIX JOANA"
                 :category     "lazer"
                 :direction    "saida"
                 :amount_cents 1000
                 :date         "2026-03-10"
                 :note         ""}
          other (assoc joana
                       :date "2026-03-11"
                       :note "obs · Conta no arquivo: Nubank")]
      (site/received-only shown batch {:entries [joana other]}))))

(deftest lines-with-the-same-description-share-the-category
  (let [shown (site/open "/" (merge sample/home (site/accepts batch)))]
    (open-review! shown)
    (site/choose! shown
                  (site/in review
                           (site/field "Categoria de PIX JOANA, 10/03/2026"))
                  "Moradia")
    (site/click! shown (line "HORTIFRUTI"))
    (site/click! shown (record-all 3))
    (site/received shown batch {:entries [{:category "moradia"}
                                          {:category "moradia"}
                                          {:category "lazer"}]})))

(def ^:private coffee
  (site/json {:description  "CAFE"
              :category     "lazer"
              :direction    "saida"
              :amount_cents 1000
              :date         "2026-03-10"
              :note         ""
              :closed       false}))

(defn- entries-of
  [entries]
  (site/gives reviewing {"entries" entries}))

(deftest an-account-is-for-all-or-the-one-of-the-file
  (let [shown   (site/open
                 "/"
                 (merge sample/accounts
                        (entries-of [(sample/edited coffee {:account "bank"})
                                     (sample/edited coffee
                                                    {:date "2026-03-11"})])
                        (site/refuses batch 409 "month_closed")))
        account (site/in review (site/field "Conta do extrato"))]
    (open-review! shown)
    (site/chosen shown account "A que está no arquivo")
    (site/click! shown (record-all 2))
    (site/has shown (site/in review (site/alert)) "O mês está fechado.")
    (site/choose! shown account "Sem conta")
    (site/click! shown (record-all 2))
    (site/choose! shown account "Carteira")
    (site/click! shown (record-all 2))
    (is (= [["bank" nil] [nil nil] ["wallet" "wallet"]]
           (map (fn [body]
                  (map #(get % "account") (get body "entries")))
                (site/bodies shown batch))))
    (is (apply = (site/request-keys shown batch)))))

(deftest an-account-that-only-the-file-knows-is-created
  (let [shown  (site/open "/"
                          (merge sample/home
                                 (site/gives "POST /accounts"
                                             (site/json {:id "nubank"}))
                                 (site/accepts batch)))
        create (site/in review (site/button "Criar a conta Nubank"))]
    (open-review! shown)
    (site/click! shown create)
    (site/gone shown create)
    (site/click! shown (record-all 2))
    (site/received shown "POST /accounts" {:name          "Nubank"
                                           :initial_cents 0})
    (site/received shown batch {:entries [{}
                                          {:account "nubank"
                                           :note    "obs"}]})))

(deftest a-closed-month-is-never-marked
  (let [shown    (site/open "/" sample/home)
        mark-all (site/in review (site/checkbox "Marcar todos"))]
    (open-review! shown)
    (site/click! shown mark-all)
    (site/sees shown (site/in review (site/text "3 de 4 marcados")))
    (site/click! shown mark-all)
    (site/disabled shown (record-all 0))))

(deftest a-long-file-is-shown-little-by-little
  (let [shown (site/open "/"
                         (merge sample/bare-home
                                (entries-of (vec (repeat 105 coffee)))))
        lines #(count (site/names shown
                                  (site/in review
                                           (site/field "Categoria de "))))]
    (open-review! shown)
    (is (= 100 (lines)))
    (site/enabled shown (record-all 105))
    (site/click! shown (site/in review (site/button "Mostrar mais 5")))
    (is (= 105 (lines)))))

;; Receipts.

(def ^:private proving "PUT /transactions/rent/receipt")
(def ^:private receipt (site/dialog "Comprovante"))
(def ^:private proved
  (sample/home-with (sample/edited sample/rent {:has_receipt true})))

(defn- send-receipt!
  [shown]
  (site/click! shown (site/button "Comprovante de Aluguel,"))
  (site/attach! shown (site/in receipt file) ["nota.pdf"])
  (site/click! shown (site/in receipt send-files)))

(deftest a-receipt-is-attached
  (let [shown (site/open "/" (merge sample/bare-home (site/accepts proving)))]
    (send-receipt! shown)
    (site/gone shown receipt)
    (site/received-only shown proving "nota.pdf")))

(deftest a-receipt-opens-in-another-tab
  (let [shown   (site/open "/" proved)
        opening (site/link "Ver comprovante de Aluguel,")]
    (site/attribute shown opening :href "/api/transactions/rent/receipt")
    (site/attribute shown opening :target "_blank")))

(deftest a-receipt-is-removed-after-a-question
  (let [request "DELETE /transactions/rent/receipt"
        shown   (site/open "/" (merge proved (site/accepts request)))]
    (site/click! shown (site/button "Comprovante de Aluguel,"))
    (site/click! shown (site/in receipt (site/button "Remover")))
    (site/sees shown
               (site/text "Remover o comprovante? Não dá para desfazer."))
    (site/untouched shown)))

(deftest a-refused-receipt-tells-why
  (doseq [[status code fields message]
          [[422 "invalid_value" ["receipt"]
            "O arquivo não é uma foto (JPEG, PNG ou WebP) nem um PDF."]
           [409 "receipts_full" []
            "Os comprovantes já ocupam os 20 MB"]]]
    (testing code
      (let [shown (site/open "/"
                             (merge sample/bare-home
                                    (site/refuses proving
                                                  status
                                                  code
                                                  :fields fields)))]
        (send-receipt! shown)
        (site/has shown (site/in receipt (site/alert)) message)))))

;; Fiscal coupons.

(def ^:private address "https://www.fazenda.sp.gov.br/qrcode?p=synthetic")
(def ^:private recording "PUT /transactions/rent/coupon")
(def ^:private reading "POST /coupons/link")
(def ^:private reader (site/dialog "Cupom fiscal"))
(def ^:private coupon (site/dialog "Cupom de Mercado Azul"))
(def ^:private keep-coupon (site/in coupon (site/button "Guardar cupom")))

(defn- read-link!
  [shown]
  (site/click! shown (site/button "Cupom fiscal"))
  (site/write! shown (site/in reader (site/field "Link do QR code")) address)
  (site/click! shown (site/in reader (site/button "Ler link"))))

(deftest a-coupon-goes-to-the-expense-that-is-already-there
  (let [shown (site/open "/" (merge sample/coupons (site/accepts recording)))]
    (read-link! shown)
    (site/sees shown
               (site/in coupon
                        (site/text (str "Achamos um gasto igual na planilha. "
                                        "Os itens vão para ele, sem contar "
                                        "duas vezes."))))
    (site/gone shown (site/in coupon (site/field "Valor")))
    (site/sees shown (site/in coupon (site/row "Banana 0,558 KG")))
    (site/click! shown keep-coupon)
    (site/gone shown coupon)
    (is (= [(sample/answer :coupons "GET /transactions/rent/coupon")]
           (site/bodies shown recording)))))

(deftest only-the-items-of-a-new-expense-are-sent-again
  (let [shown (site/open "/"
                         (merge sample/coupons
                                (site/gives "POST /transactions" sample/rent)
                                (site/refuses recording 500 "")))
        value (site/in coupon (site/field "Valor"))]
    (read-link! shown)
    (site/choose! shown
                  (site/in coupon (site/field "Lançamento"))
                  "Criar um novo")
    (site/value shown value "33,20")
    (site/click! shown keep-coupon)
    (site/sees shown
               (site/in coupon
                        (site/text (str "O gasto já está na planilha. Faltam "
                                        "só os itens: tente de novo."))))
    (site/gone shown value)
    (site/answer! shown (site/accepts recording))
    (site/click! shown keep-coupon)
    (site/gone shown coupon)
    (is (= 1 (count (site/bodies shown "POST /transactions"))))))

(deftest a-coupon-is-never-recorded-twice
  (let [matching (str "GET /transactions/coupon-matches?key="
                      (apply str (repeat 44 "1"))
                      "&total_cents=3320&date=2026-04-15")
        shown    (site/open "/"
                            (merge sample/coupons
                                   (site/gives matching
                                               {"recorded" sample/rent
                                                "similar"  []})))]
    (read-link! shown)
    (site/sees shown
               (site/in coupon
                        (site/text
                         "Este cupom já está em “Aluguel”, de 06/04/2026.")))
    (site/gone shown keep-coupon)))

(deftest a-coupon-comes-from-a-file-when-its-site-does-not-show-it
  (let [shown (site/open "/"
                         (merge sample/coupons
                                (site/refuses reading
                                              502
                                              "tax_office_unavailable")
                                (site/gives "POST /coupons/file"
                                            (sample/answer :coupons
                                                           reading))))]
    (read-link! shown)
    (site/has shown
              (site/in reader (site/alert))
              "O site da Sefaz não mostrou o cupom.")
    (site/attribute shown
                    (site/in reader (site/link "Abrir o link em outra aba"))
                    :href
                    address)
    (site/attach! shown (site/in reader file) ["cupom.html"])
    (site/click! shown (site/in reader send-files))
    (site/sees shown coupon)))

(deftest a-link-that-is-not-of-a-coupon-never-opens
  (let [shown (site/open "/"
                         (merge sample/coupons
                                (site/refuses reading
                                              422
                                              "invalid_coupon_link")))]
    (read-link! shown)
    (site/has shown
              (site/in reader (site/alert))
              "O link não é o de um cupom fiscal.")
    (site/gone shown (site/in reader (site/link)))))

(def ^:private open-camera (site/in reader (site/button "Abrir câmera")))

(deftest the-camera-finds-a-coupon
  (let [shown (site/open "/"
                         sample/coupons
                         :camera ["" "000201 payment" address])]
    (site/click! shown (site/button "Cupom fiscal"))
    (site/click! shown open-camera)
    (site/sees shown coupon)
    (is (not (site/looking? shown)))
    (site/received-only shown reading {:link address})))

(deftest the-camera-closes-when-the-person-gives-up
  (let [shown (site/open "/" sample/coupons :camera [])]
    (site/click! shown (site/button "Cupom fiscal"))
    (site/click! shown open-camera)
    (is (site/looking? shown))
    (site/click! shown (site/in reader (site/button "Fechar câmera")))
    (is (not (site/looking? shown)))
    (site/sees shown open-camera)))

(deftest a-computer-without-a-camera-does-not-offer-it
  (let [shown (site/open "/" sample/coupons)]
    (site/click! shown (site/button "Cupom fiscal"))
    (site/gone shown open-camera)))

(deftest an-entry-shows-the-items-of-its-coupon
  (let [request "DELETE /transactions/rent/coupon"
        discard (site/button "Remover cupom")
        shown   (site/open "/"
                           (merge sample/coupons
                                  (sample/home-with
                                   (sample/edited sample/rent
                                                  {:has_coupon true}))
                                  (site/accepts request)))]
    (site/click! shown (site/button "Ver itens de Aluguel"))
    (site/sees shown (site/row "Café 500g"))
    (site/click! shown discard)
    (site/click! shown (site/in (site/dialog "Remover cupom") discard))
    (site/received-only shown request nil)))

;; Prices.

(def ^:private comparing "POST /transactions/inflation")
(def ^:private planning "POST /transactions/shopping")

(deftest each-product-has-its-inflation-and-its-cheapest-store
  (let [shown (site/open "/precos" sample/coupons)]
    (site/has shown
              (site/in (site/region "Produtos") (site/row "Café 500g"))
              "+30%" "Mercado Verde")))

(deftest the-inflation-of-the-person-is-beside-the-official-one
  (let [shown     (site/open "/precos" sample/coupons)
        inflation (site/region "Sua inflação")]
    (site/has shown inflation
              "+8%"
              (str "Pelo IPCA, contado até março de 2026, ela custaria "
                   "R$ 100,38."))
    (site/has shown (site/in inflation (site/row "Café 500g")) "+ R$ 12,00")
    (site/gone shown (site/in inflation (site/row "Arroz")))
    (site/received-only shown comparing {:index [{:month     "2026-02"
                                                  :change_bp 70}
                                                 {:month     "2026-03"
                                                  :change_bp -32}]})))

(deftest the-inflation-needs-not-the-official-one
  (let [shown (site/open "/precos"
                         (merge sample/coupons
                                (site/refuses "GET /coupons/official-inflation"
                                              404
                                              "not_found")))]
    (site/received shown comparing {:index []})))

(deftest too-few-purchases-have-no-inflation
  (let [shown (site/open "/precos"
                         (merge sample/coupons
                                (site/gives comparing
                                            (site/json {:count       2
                                                        :needed      5
                                                        :needed_days 28
                                                        :basket      nil
                                                        :products    []}))))]
    (site/sees shown
               (site/text (str "Ainda não dá para calcular. Faltam compras "
                               "repetidas: 2 de 5 produtos comprados de novo "
                               "depois de pelo menos 28 dias.")))))

(deftest a-list-tells-where-it-costs-less
  (let [shown       (site/open "/precos" sample/coupons)
        shopping    (site/region "Lista de compras")
        adding      (site/dialog "Adicionar item")
        quantity    (site/in adding (site/field "Quantidade"))
        add         (site/in adding (site/button "Adicionar item"))
        trip        (site/dialog "Mudar o custo")
        explanation (site/in shopping
                             (site/text
                              (str "Monte a lista e veja em qual loja ela saiu "
                                   "mais barata nas suas últimas compras.")))]
    (site/sees shown explanation)
    (site/click! shown (site/button "Pôr na lista Café 500g"))
    (site/write! shown quantity "0")
    (site/click! shown add)
    (site/invalid shown quantity)
    (site/write! shown quantity "2")
    (site/click! shown add)
    (site/gone shown adding)
    (site/received shown
                   planning
                   {:items           [{:description "Café 500g"
                                       :unit        "UN"
                                       :quantity_e4 20000}]
                    :trip_cost_cents 1000})
    (site/has shown shopping
              "Mais barato em Mercado Azul e Mercado Verde: R$ 94,00"
              "Indo só a Mercado Azul, sai por R$ 108,00."
              "Nessas compras não tinha: Queijo."
              "Sem preço nos últimos 12 meses: Chá.")
    (site/has shown (site/in shopping (site/row "Café 500g")) "10/02/2026")
    (site/click! shown (site/in shopping (site/button "Mudar o custo")))
    (site/write! shown (site/in trip (site/field "Custo de cada ida")) "0")
    (site/click! shown (site/in trip save))
    (site/received shown planning {:trip_cost_cents 0})
    (testing "it stays in the browser"
      (site/open-again! shown "/precos")
      (site/has shown shopping "Mais barato em Mercado Azul"))
    (site/click! shown (site/in shopping (site/button "Tirar Café 500g")))
    (site/sees shown explanation)))

(deftest the-page-of-prices-tells-how-to-start
  (let [shown (site/open "/precos"
                         (site/gives "GET /transactions/prices"
                                     (site/json
                                      {:basket   {:count        0
                                                  :before_cents 0
                                                  :now_cents    0
                                                  :change_bp    0}
                                       :products []})))]
    (site/sees shown
               (site/text (str "Nenhum cupom ainda. Leia o QR code de uma "
                               "compra para começar.")))))

;; The history.

(def ^:private archives "GET /archives")
(def ^:private known (sample/answer :history archives))

(defn- year
  [number howmany]
  {:year                  number
   :month_count           howmany
   :monthly_income_cents  250000
   :monthly_expense_cents 75000
   :summary               {:income_cents     500000
                           :expense_cents    150000
                           :balance_cents    350000
                           :spending_rate_bp 3000}})

(deftest months-are-compared-and-years-once-there-are-two
  (let [shown  (site/open "/historico" sample/history)
        months (site/region "Mês a mês")
        years  (site/region "Ano a ano")]
    (site/has shown (site/in months (site/row "fevereiro de 2026")) "30%")
    (site/has shown
              (site/in (site/region "Gastos por categoria, mês a mês")
                       (site/row "Lazer"))
              "R$ 1.500,00 —")
    (site/gone shown years)
    (site/answer! shown
                  (merge (site/gives archives
                                     (sample/edited known
                                                    {:years [(year 2025 12)
                                                             (year 2026 2)]}))
                         (site/accepts "DELETE /archives/file")))
    (site/click! shown (site/button "Remover banco.xlsx"))
    (site/click! shown (site/in (site/dialog "Remover arquivo")
                                (site/button "Remover")))
    (site/has shown (site/in years (site/row "2025 12")) "R$ 750,00")))

(deftest only-an-imported-file-is-removed
  (let [shown (site/open "/historico" sample/history)]
    (is (= ["Remover banco.xlsx"]
           (site/names shown (site/button "Remover "))))))

(deftest the-history-is-cleared-after-a-question
  (let [shown (site/open "/historico"
                         (merge sample/history
                                (site/accepts "DELETE /archives")))]
    (site/click! shown (site/button "Limpar histórico"))
    (site/untouched shown)
    (site/answer! shown
                  (site/gives archives
                              (sample/edited known {:archives []
                                                    :months   []
                                                    :years    []
                                                    :spending []
                                                    :count    0})))
    (site/click! shown (site/button "Apagar tudo"))
    (site/sees shown
               (site/text (str "Feche um mês ou importe um arquivo para "
                               "comparar os períodos.")))))

(deftest several-files-are-imported-at-once
  (let [files ["a.xlsx" "b.xls" "c.csv"]
        shown (site/open "/historico"
                         (merge sample/history
                                (site/accepts "POST /archives")))]
    (site/click! shown (site/button "Importar planilha"))
    (site/attach! shown file files)
    (site/click! shown send-files)
    (site/received-only shown "POST /archives" files)))

(deftest the-history-is-saved-as-a-report
  (let [request "GET /reports/history"
        report  (site/button "Relatório PDF")
        shown   (site/open "/historico"
                           (merge sample/history (site/gives request nil)))]
    (site/click! shown report)
    (site/enabled shown report)
    (is (= ["fintrack-historico.pdf"] (site/saved-files shown)))
    (testing "or says why not"
      (site/answer! shown (site/refuses request 503 "unavailable"))
      (site/click! shown report)
      (site/has shown (site/alert) "O serviço está ocupado.")
      (is (= ["fintrack-historico.pdf"] (site/saved-files shown))))))

;; Settings.

(def ^:private adding-category (site/dialog "Nova categoria"))

(deftest only-a-category-of-the-person-is-removed
  (let [shown (site/open
               "/ajustes"
               (merge (site/gives "GET /categories"
                                  (site/json [{:id      "moradia"
                                               :label   "Moradia"
                                               :icon    "🏠"
                                               :removed false}
                                              {:id      "custom-1"
                                               :label   "Antiga"
                                               :icon    "🏷️"
                                               :removed true}
                                              {:id      "custom-2"
                                               :label   "Pet"
                                               :icon    "🐾"
                                               :removed false}]))
                      (site/accepts "DELETE /categories/custom-2")))]
    (site/sees shown (site/row "Moradia"))
    (site/gone shown (site/row "Antiga"))
    (site/gone shown (site/button "Remover Moradia"))
    (site/click! shown (site/button "Remover Pet"))
    (site/answer! shown (site/gives "GET /categories"
                                    (sample/answer :home "GET /categories")))
    (site/click! shown (site/in (site/dialog "Remover categoria")
                                (site/button "Remover")))
    (site/gone shown (site/row "Pet"))))

(deftest a-name-that-is-taken-keeps-the-window-open
  (let [shown (site/open "/ajustes"
                         (merge sample/bare-home
                                (site/refuses "POST /categories"
                                              409
                                              "duplicate")))]
    (site/click! shown (site/button "Nova categoria"))
    (site/write! shown (site/in adding-category (site/field "Nome")) "Lazer")
    (site/click! shown (site/in adding-category save))
    (site/has shown
              (site/in adding-category (site/alert))
              "Já existe um item igual.")
    (site/received-only shown "POST /categories" {:label "Lazer"
                                                  :icon  ""})))

(deftest the-open-months-are-cleared-after-a-question
  (let [shown (site/open "/ajustes"
                         (merge sample/bare-home
                                (site/accepts "DELETE /transactions")))]
    (site/click! shown (site/button "Limpar lançamentos"))
    (site/untouched shown)
    (site/click! shown (site/button "Apagar tudo"))
    (site/received-only shown "DELETE /transactions" nil)))

;; The backup.

(def ^:private restore (site/button "Restaurar backup"))
(def ^:private confirm (site/button "Trocar tudo"))
(def ^:private restoring "PUT /backup")

(defn- restore!
  [shown file-name]
  (site/click! shown restore)
  (site/attach! shown file [file-name])
  (site/click! shown confirm))

(deftest a-backup-replaces-everything
  (let [shown (site/open "/ajustes"
                         (site/gives restoring
                                     (site/json {:skipped_drafts 2})))]
    (restore! shown "fintrack.edn")
    (site/gone shown (site/dialog "Restaurar backup"))
    (site/sees shown
               (site/text (str "Backup restaurado. 2 rascunho(s) sem dados "
                               "completos ficaram de fora.")))
    (site/received-only shown restoring "fintrack.edn")))

(deftest a-file-that-is-not-a-backup-is-refused
  (let [shown (site/open "/ajustes"
                         (merge sample/bare-home
                                (site/refuses restoring
                                              422
                                              "unreadable_backup")))]
    (restore! shown "foto.png")
    (site/has shown
              (site/alert)
              "O arquivo não é um backup do FinTrack.")))

(deftest a-file-that-changed-is-chosen-again
  (let [shown (site/open "/ajustes" {})]
    (restore! shown {:name     "fintrack.edn"
                     :changed? true})
    (site/has shown
              (site/in (site/dialog "Restaurar backup") (site/alert))
              (str "O arquivo mudou depois de escolhido. Escolha o arquivo de "
                   "novo."))
    (site/untouched shown)))

(deftest a-backup-needs-a-file
  (let [shown (site/open "/ajustes" {})]
    (site/click! shown restore)
    (site/disabled shown confirm)))
