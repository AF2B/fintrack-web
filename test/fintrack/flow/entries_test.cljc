(ns fintrack.flow.entries-test
  "The entries of a month: reading, filtering, writing and deleting."
  (:require
   [clojure.test :refer [deftest is testing]]
   [fintrack.testing.sample :as sample]
   [fintrack.testing.site :as site]))

(def ^:private entries (site/region "Lançamentos"))
(def ^:private adding (site/dialog "Novo lançamento"))
(def ^:private editing (site/dialog "Editar lançamento"))
(def ^:private question (site/dialog "Excluir lançamento"))
(def ^:private add (site/button "Novo lançamento"))
(def ^:private edit-rent (site/button "Editar Aluguel,"))
(def ^:private mark-all (site/checkbox "Marcar todos os da lista"))
(def ^:private move (site/button "Trocar"))
(def ^:private move-to (site/field "Trocar para…"))
(def ^:private undo (site/button "Desfazer"))
(def ^:private month (site/field "Mês"))

(def ^:private save (site/button "Salvar"))
(def ^:private delete (site/button "Excluir"))

(defn- line
  [called]
  (site/in entries (site/row called)))

(defn- closed-april
  []
  (site/gives sample/april-request
              (sample/edited sample/april {:closed true})))

;; A month.

(deftest a-month-has-its-totals-and-entries
  (let [shown (site/open "/" sample/bare-home)]
    (site/has shown (line "Aluguel")
              "06/04/2026" "🏠 Moradia" "Saída" "− R$ 1.500,00")
    (site/has shown (line "Salário") "1/3")
    (site/has shown (site/region "Para onde foi") "Moradia")
    (site/sees shown (site/text "R$ 3.500,00"))
    (site/sees shown (site/text "30%"))))

(defn- listed
  [shown & expected]
  (is (= (map #(str "Marcar " %) expected)
         (rest (site/names shown
                           (site/in entries (site/checkbox "Marcar ")))))))

(deftest a-person-chooses-the-order-of-the-entries
  (let [garage      (sample/edited sample/rent
                                   {:id          "rent-2"
                                    :description "Aluguel da vaga"})
        cinema      (sample/edited sample/rent
                                   {:id           "cinema"
                                    :description  "Cinema"
                                    :amount_cents 4500
                                    :date         "2026-04-20"})
        shown       (site/open "/" (sample/home-with sample/salary
                                                     sample/rent
                                                     garage
                                                     cinema))
        order       (site/field "Ordem")
        salary-line "Salário, 05/04/2026"
        rent-line   "Aluguel, 06/04/2026"
        garage-line "Aluguel da vaga, 06/04/2026"
        cinema-line "Cinema, 20/04/2026"]
    (listed shown salary-line rent-line garage-line cinema-line)
    (site/choose! shown order "Mais recentes")
    (listed shown cinema-line rent-line garage-line salary-line)
    (site/choose! shown order "Maior valor")
    (listed shown salary-line rent-line garage-line cinema-line)))

(deftest another-month-opens
  (let [shown (site/open "/" sample/bare-home)]
    (site/choose! shown month "março de 2026")
    (site/sees shown (site/text "Nenhum lançamento neste mês."))
    (site/sees shown (site/text "Nenhuma saída neste mês."))
    (site/sees shown (site/text "—"))))

(deftest a-closed-month-offers-no-changes
  (let [shown (site/open "/" (merge sample/bare-home (closed-april)))]
    (site/sees shown (line "Aluguel"))
    (site/sees shown (site/text "Mês fechado"))
    (site/gone shown (site/button "Editar"))
    (site/gone shown (site/button "Excluir"))
    (site/gone shown (site/checkbox))))

(deftest a-failed-request-shows-its-number-and-recovers
  (let [shown (site/open "/"
                         (merge sample/bare-home
                                (site/refuses "GET /months"
                                              401
                                              "unauthenticated")))]
    (site/has shown (site/alert) "Sua sessão terminou" site/request-id)
    (site/answer! shown (site/gives "GET /months"
                                    (sample/answer :home "GET /months")))
    (site/click! shown (site/button "Tentar de novo"))
    (site/sees shown (line "Aluguel"))))

(deftest a-failed-refresh-loses-nothing
  (let [shown       (site/open "/" sample/bare-home)
        description (site/in adding (site/field "Descrição"))]
    (site/click! shown add)
    (site/write! shown description "Mercado")
    (site/answer! shown (site/refuses sample/april-request
                                      401
                                      "unauthenticated"))
    (site/come-back-later! shown)
    (site/has shown (site/alert) "Sua sessão terminou")
    (site/value shown description "Mercado")
    (site/sees shown (line "Aluguel"))
    (site/answer! shown (site/gives sample/april-request sample/april))
    (site/click! shown (site/in (site/alert) (site/button "Tentar de novo")))
    (site/gone shown (site/alert))))

(deftest close-expenses-tell-when-they-are-not-recorded
  (let [shown    (site/open "/" sample/home)
        upcoming (site/region "Contas a vencer")
        note     "Recorrente ainda não lançado"]
    (site/has-not shown (site/in upcoming (site/row "Aluguel")) note)
    (site/has shown (site/in upcoming (site/row "Internet")) note)))

(def ^:private spendable (site/region "Quanto posso gastar hoje"))

(deftest what-can-be-spent-today-has-the-account-behind-it
  (let [shown    (site/open "/" sample/home)
        about    #(site/in spendable (site/row %))]
    (site/has shown spendable
              "R$ 730,00"
              (str "Conta tudo o que vence até 04/05/2026, véspera de Salário "
                   "(R$ 5.000,00).")
              (str "Aula particular, de 10/04/2026, ainda não foi lançado e "
                   "ficou de fora."))
    (site/has shown (about "Guardar para as metas neste mês") "− R$ 150,00")
    (site/has shown (about "Internet") "Recorrente ainda não lançado")
    (site/has shown (about "Fatura · Cartão") "− R$ 1.700,00")
    (site/has shown (about "Pagamento de cartão · Cartão") "28/04/2026")
    (site/choose! shown month "março de 2026")
    (site/gone shown spendable)))

(deftest what-is-missing-stays-when-a-refresh-fails
  (let [lacking (sample/edited (sample/answer :home sample/allowance-request)
                               {:amount_cents  0
                                :missing_cents 2000
                                :income        nil
                                :late          []})
        shown (site/open "/"
                         (merge sample/home
                                (site/gives sample/allowance-request lacking)))]
    (site/has shown spendable
              "Faltam R$ 20,00 em 02/05/2026"
              "Nenhum recebimento previsto até lá.")
    (site/answer! shown (site/gives sample/allowance-request nil))
    (site/come-back-later! shown)
    (site/sees shown spendable)))

(deftest a-month-is-compared-with-the-one-before
  (let [shown (site/open "/" sample/home)
        panel (site/region "O que mudou")]
    (site/has shown panel
              (str "R$ 100,00 a mais que em março de 2026. Os dois meses "
                   "contam só até o dia 15."))
    (site/has shown (site/in panel (site/row "Moradia")) "+ R$ 200,00")
    (site/has shown (site/in panel (site/row "Lazer")) "− R$ 100,00")))

(deftest a-budget-is-shown-only-under-pressure
  (let [shown    (site/open "/" sample/bare-home)
        pressure (site/region "Orçamentos sob pressão")]
    (site/has shown pressure "Moradia")
    (site/has-not shown pressure "Lazer")
    (site/choose! shown month "março de 2026")
    (site/sees shown (site/text "Nenhuma saída neste mês."))
    (site/gone shown pressure)))

(deftest a-month-is-saved-as-a-report
  (let [shown (site/open "/"
                         (merge sample/bare-home
                                (site/gives "GET /reports/months/2026-04"
                                            nil)))]
    (site/click! shown (site/button "Relatório PDF"))
    (site/sees shown (site/button "Relatório PDF"))
    (is (= ["fintrack-2026-04.pdf"] (site/saved-files shown)))))

;; The filter.

(deftest the-services-filter-the-entries
  (let [shown (site/open "/"
                         (merge sample/bare-home
                                (site/gives
                                 (str "GET /transactions?month=2026-04"
                                      "&category=lazer")
                                 (sample/sheet-with []))))]
    (site/choose! shown (site/in entries (site/field "Categoria")) "Lazer")
    (site/sees shown (site/text "Nenhum lançamento com este filtro."))
    (site/click! shown (site/button "Limpar filtro"))
    (site/sees shown (line "Aluguel"))))

(deftest the-summary-opens-the-entries-of-a-category
  (let [request  (str "GET /transactions?month=2026-04&category=moradia"
                      "&direction=saida")
        shown    (site/open "/"
                            (merge sample/bare-home
                                   (site/gives request
                                               (sample/sheet-with
                                                [sample/rent]))))]
    (site/click! shown (site/in (site/region "Para onde foi")
                                (site/button "Moradia")))
    (site/gone shown (line "Salário"))
    (site/focused shown entries)
    (site/value shown
                (site/in entries (site/field "Categoria"))
                "moradia")))

(deftest the-filter-waits-for-a-whole-year
  (let [request "GET /transactions?month=2026-04&from=2026-04-06"
        from    (site/field "De")
        shown   (site/open "/"
                           (merge sample/bare-home
                                  (site/gives request
                                              (sample/sheet-with
                                               [sample/rent]))))]
    ;; What the browser reports while a person types 2026.
    (doseq [typed ["0002-04-06" "0020-04-06" "0202-04-06"]]
      (site/write! shown from typed))
    (site/sees shown (line "Salário"))
    (site/write! shown from "2026-04-06")
    (site/gone shown (line "Salário"))
    (is (= 1 (count (site/bodies shown request))))))

(deftest a-search-goes-to-every-month-only-with-a-filter
  (let [found (site/dialog "Em todos os meses")
        every (site/button "Procurar em todos os meses")
        shown (site/open "/"
                         (merge sample/bare-home
                                (site/gives
                                 "GET /transactions?month=2026-04&search=alu"
                                 sample/april)))]
    (site/gone shown every)
    (site/write! shown (site/field "Buscar") "alu")
    (site/click! shown every)
    (site/has shown found "R$ 4.500,00")
    (site/has shown (site/in found (site/row "06/03/2026")) "com multa")
    (site/click! shown
                 (site/in found
                          (site/button
                           "Abrir o mês de Aluguel, 06/03/2026")))
    (site/gone shown found)
    (site/chosen shown month "março de 2026")))

;; Writing.

(deftest a-new-entry-is-in-cents-and-opens-its-month
  (let [shown (site/open "/"
                         (merge sample/bare-home
                                (site/gives "POST /transactions" sample/rent)))
        write #(site/write! shown (site/in adding (site/field %1)) %2)]
    (site/click! shown add)
    (write "Descrição" "Cinema")
    (write "Valor" "1.045,5")
    (site/choose! shown (site/in adding (site/field "Categoria")) "Lazer")
    (write "Data" "2026-03-20")
    (site/click! shown (site/in adding save))
    (site/gone shown adding)
    (site/sees shown (site/text "Nenhum lançamento neste mês."))
    (site/received-only shown
                        "POST /transactions"
                        {:description  "Cinema"
                         :category     "lazer"
                         :direction    "saida"
                         :amount_cents 104550
                         :date         "2026-03-20"
                         :note         ""})))

(deftest a-category-of-income-chooses-the-direction
  (let [shown     (site/open "/" sample/bare-home)
        category  (site/in adding (site/field "Categoria"))
        direction (site/in adding (site/field "Tipo"))]
    (site/click! shown add)
    (site/choose! shown category "Salário")
    (site/value shown direction "entrada")
    (site/choose! shown category "Lazer")
    (site/value shown direction "saida")
    (testing "until the person says otherwise"
      (site/choose! shown direction "Entrada")
      (site/choose! shown category "Moradia")
      (site/value shown direction "entrada"))))

(deftest a-failed-entry-is-sent-again-with-the-same-key
  (let [shown (site/open "/"
                         (merge sample/bare-home
                                (site/refuses "POST /transactions"
                                              502
                                              "service_unavailable")))]
    (site/click! shown add)
    (site/write! shown (site/in adding (site/field "Descrição")) "Cinema")
    (site/write! shown (site/in adding (site/field "Valor")) "45")
    (site/click! shown (site/in adding save))
    (site/sees shown (site/in adding (site/alert)))
    (site/answer! shown (site/gives "POST /transactions" sample/rent))
    (site/click! shown (site/in adding save))
    (site/gone shown adding)
    (let [sent (site/request-keys shown "POST /transactions")]
      (is (= 2 (count sent)))
      (is (some? (first sent)))
      (is (apply = sent)))))

(deftest giving-up-changes-nothing
  (let [shown (site/open "/" sample/bare-home)]
    (site/click! shown add)
    (site/click! shown (site/in adding (site/button "Cancelar")))
    (site/gone shown adding)
    (site/untouched shown)))

(deftest a-removed-category-is-only-of-the-entry-that-has-it
  (let [shown (site/open "/"
                         (sample/home-with
                          (sample/edited sample/rent {:category "custom-1"})))]
    (site/click! shown add)
    (site/sees shown (site/in adding (site/option "Lazer")))
    (site/gone shown (site/in adding (site/option "Antiga")))
    (site/click! shown (site/in adding (site/button "Cancelar")))
    (site/click! shown edit-rent)
    (site/chosen shown
                 (site/in editing (site/field "Categoria"))
                 "🏷️ Antiga (excluída)")))

(deftest an-entry-is-the-start-of-another-one
  (let [shown (site/open "/"
                         (merge sample/bare-home
                                (site/gives "POST /transactions" sample/rent)))
        copy  (site/button "Fazer uma cópia")
        date  (site/in adding (site/field "Data"))]
    (site/click! shown edit-rent)
    (site/click! shown (site/in editing copy))
    (site/focused shown date)
    (site/gone shown (site/in adding copy))
    (site/write! shown date "2026-05-06")
    (site/click! shown (site/in adding save))
    (site/gone shown adding)
    (site/received shown
                   "POST /transactions"
                   {:description  "Aluguel"
                    :amount_cents 150000
                    :date         "2026-05-06"
                    :note         "casa"})))

(deftest what-a-person-was-typing-repeats-every-month
  (let [shown  (site/open "/"
                          (merge sample/bare-home
                                 (site/accepts "POST /recurring")))
        amount (site/in editing (site/field "Valor"))
        again  (site/in editing (site/button "Repetir todo mês"))
        form   (site/dialog "Novo recorrente")]
    (site/click! shown edit-rent)
    (site/write! shown amount "mil")
    (site/click! shown again)
    (site/invalid shown amount)
    (site/write! shown amount "1.600,00")
    (site/write! shown (site/in editing (site/field "Data")) "2026-04-09")
    (site/click! shown again)
    (site/value shown (site/in form (site/field "Dia do mês")) "9")
    (site/click! shown (site/in form save))
    (site/gone shown form)
    (site/received shown
                   "POST /recurring"
                   {:description  "Aluguel"
                    :amount_cents 160000
                    :day          9
                    :source       "rent"})))

(deftest what-is-wrong-is-marked-before-and-after-asking-the-services
  (let [shown  (site/open "/"
                          (merge sample/bare-home
                                 (site/refuses "PUT /transactions/rent"
                                               422
                                               "invalid_value"
                                               :fields ["date"])))
        amount (site/in editing (site/field "Valor"))]
    (site/click! shown edit-rent)
    (site/value shown amount "1.500,00")
    (site/write! shown amount "mil")
    (site/click! shown (site/in editing save))
    (site/invalid shown amount)
    (site/untouched shown)
    (site/write! shown amount "10")
    (site/click! shown (site/in editing save))
    (site/has shown
              (site/in editing (site/alert))
              "Confira os campos marcados.")
    (site/invalid shown (site/in editing (site/field "Data")))
    (site/valid shown amount)))

;; Deleted entries.

(deftest a-deleted-entry-comes-back
  (let [restoring (site/in-turn "POST /transactions/restore"
                                (site/refuses "" 409 "month_closed")
                                (site/accepts ""))
        shown     (site/open "/"
                             (merge sample/bare-home
                                    (site/accepts "POST /transactions/delete")
                                    restoring))
        rent      (site/button "Excluir Aluguel,")]
    (site/click! shown rent)
    (site/sees shown question)
    (site/untouched shown)
    (site/answer! shown (site/gives sample/april-request
                                    (sample/edited sample/march
                                                   {:month "2026-04"})))
    (site/click! shown (site/in question delete))
    (site/gone shown question)
    (site/sees shown (site/text "“Aluguel” foi excluído."))
    (site/sees shown (site/text "Nenhum lançamento neste mês."))
    (site/click! shown undo)
    (site/has shown (site/alert) "O mês está fechado.")
    (site/answer! shown (site/gives sample/april-request sample/april))
    (site/click! shown undo)
    (site/sees shown rent)
    (site/gone shown undo)
    (site/received-only shown "POST /transactions/delete" {:ids ["rent"]})))

(deftest an-entry-comes-back-even-when-its-month-went-away
  (let [cinema (sample/edited sample/rent
                              {:id          "cinema"
                               :description "Cinema"
                               :date        "2026-03-10"})
        march  (sample/edited (sample/sheet-with [cinema]) {:month "2026-03"})
        shown  (site/open "/"
                          (merge sample/bare-home
                                 (site/gives "GET /transactions?month=2026-03"
                                             march)
                                 (site/accepts "POST /transactions/delete")
                                 (site/accepts "POST /transactions/restore")))]
    (site/choose! shown month "março de 2026")
    (site/click! shown (site/button "Excluir Cinema,"))
    (site/answer! shown (site/gives "GET /months"
                                    (site/json {:current "2026-04"
                                                :months  ["2026-04"]})))
    (site/click! shown (site/in question delete))
    (site/sees shown (site/button "Excluir Aluguel,"))
    (site/answer! shown (site/gives "GET /months"
                                    (sample/answer :home "GET /months")))
    (site/click! shown undo)
    (site/sees shown (site/button "Excluir Cinema,"))
    (site/gone shown undo)))

;; Several entries.

(deftest entries-move-to-a-category-together
  (let [shown (site/open "/"
                         (merge sample/bare-home
                                (site/accepts "POST /transactions/category")))]
    (site/click! shown mark-all)
    (site/sees shown (site/text "2 marcados"))
    (site/click! shown (site/checkbox "Marcar Salário"))
    (site/disabled shown move)
    (site/choose! shown move-to "Lazer")
    (site/click! shown move)
    (site/gone shown move)
    (site/received-only shown
                        "POST /transactions/category"
                        {:ids      ["rent"]
                         :category "lazer"})))

(deftest entries-move-to-an-account-together
  (let [shown (site/open "/"
                         (merge sample/accounts
                                (site/accepts "POST /transactions/account")))]
    (site/click! shown mark-all)
    (site/choose! shown move-to "Carteira")
    (site/click! shown move)
    (site/received-only shown
                        "POST /transactions/account"
                        {:ids     ["salary" "rent"]
                         :account "wallet"})))

(deftest a-failure-is-forgotten-once-other-entries-are-marked
  (let [shown (site/open "/"
                         (merge sample/bare-home
                                (site/refuses "POST /transactions/category"
                                              502
                                              "")))]
    (site/click! shown mark-all)
    (site/choose! shown move-to "Lazer")
    (site/click! shown move)
    (site/sees shown (site/alert))
    (site/click! shown (site/button "Desmarcar"))
    (site/click! shown mark-all)
    (site/sees shown (site/text "2 marcados"))
    (site/gone shown (site/alert))))

(deftest what-is-deleted-is-what-the-question-counted
  (let [shown (site/open "/"
                         (merge sample/bare-home
                                (site/refuses "POST /transactions/delete"
                                              502
                                              "")))
        both  {:ids ["salary" "rent"]}]
    (site/click! shown mark-all)
    (site/click! shown (site/button "Excluir os marcados"))
    ;; Removed from another device.
    (site/answer! shown (site/gives sample/april-request
                                    (sample/sheet-with [sample/rent])))
    (site/click! shown (site/in question delete))
    (site/sees shown (site/text "1 marcado"))
    (site/has shown question "2 lançamentos")
    (site/click! shown (site/in question delete))
    (site/received-only shown "POST /transactions/delete" both both)))

(deftest entries-are-deleted-and-come-back-together
  (let [shown (site/open "/"
                         (merge sample/bare-home
                                (site/accepts "POST /transactions/delete")
                                (site/accepts "POST /transactions/restore")))]
    (site/click! shown mark-all)
    (site/click! shown (site/button "Excluir os marcados"))
    (site/answer! shown (site/gives sample/april-request
                                    (sample/sheet-with [])))
    (site/click! shown (site/in question delete))
    (site/sees shown (site/text "2 lançamentos excluídos."))
    (site/answer! shown (site/gives sample/april-request sample/april))
    (site/click! shown undo)
    (site/value shown mark-all false)
    (site/received-only shown
                        "POST /transactions/restore"
                        {:ids ["salary" "rent"]})))

;; Closing a month.

(def ^:private close (site/button "Fechar mês"))
(def ^:private closing (site/dialog "Fechar mês"))

(deftest a-closed-month-only-opens-again
  (let [shown (site/open "/"
                         (merge sample/bare-home
                                (site/accepts "POST /months/2026-04/close")))]
    (site/click! shown close)
    (site/untouched shown)
    (site/answer! shown (closed-april))
    (site/click! shown (site/in closing close))
    (site/sees shown (site/button "Reabrir mês"))
    (site/gone shown (site/button "Editar"))))

(deftest an-empty-month-tells-why-it-does-not-close
  (let [shown (site/open "/"
                         (merge sample/bare-home
                                (site/refuses "POST /months/2026-04/close"
                                              409
                                              "month_empty")))]
    (site/click! shown close)
    (site/click! shown (site/in closing close))
    (site/has shown
              (site/in closing (site/alert))
              "O mês não tem lançamentos.")))

;; The suggested category.

(def ^:private category (site/in adding (site/field "Categoria")))
(def ^:private description (site/in adding (site/field "Descrição")))
(def ^:private suggested
  (site/in adding (site/text "Sugerida pela descrição")))

(deftest a-category-comes-from-the-description
  (let [shown (site/open "/" sample/home)]
    (site/click! shown add)
    (site/write! shown description "Cinema")
    (site/value shown category "lazer")
    (site/sees shown suggested)
    (site/choose! shown category "Moradia")
    (site/gone shown suggested)))

(deftest a-suggestion-never-changes-what-was-chosen
  (let [shown (site/open "/" sample/home)]
    (site/click! shown add)
    (site/choose! shown category "Moradia")
    (site/write! shown description "Cinema")
    (site/value shown category "moradia")
    (is (empty? (site/bodies
                 shown
                 "GET /categories/suggestion?description=Cinema")))))

(deftest a-failed-suggestion-changes-nothing
  (let [shown (site/open "/" sample/bare-home)]
    (site/click! shown add)
    (site/write! shown description "Xyz")
    (is (= 1 (count (site/bodies
                     shown
                     "GET /categories/suggestion?description=Xyz"))))
    (site/value shown category "moradia")
    (site/gone shown suggested)))
