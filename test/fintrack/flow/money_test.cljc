(ns fintrack.flow.money-test
  "Where the money is, and where it will be: accounts, cards, transfers,
   installments, recurring entries and forecasts."
  (:require
   [clojure.test :refer [deftest testing]]
   [fintrack.testing.sample :as sample]
   [fintrack.testing.site :as site]))

(def ^:private save (site/button "Salvar"))
(def ^:private delete (site/button "Excluir"))

(defn- field-of
  [place]
  #(site/in place (site/field %)))

;; Accounts.

(def ^:private transfers (site/region "Transferências"))

(deftest each-account-has-its-balance
  (let [shown  (site/open "/contas" sample/accounts)
        places (site/region "Onde está o dinheiro")]
    (site/has shown (site/in places (site/row "Banco"))
              "Banco R$ 2.500,00 -R$ 100,00")
    (testing "a removed one is only in old transfers"
      (site/gone shown (site/in places (site/row "Antiga")))
      (site/sees shown (site/in transfers (site/row "10/04/2026 Antiga"))))))

(deftest an-account-may-start-in-debt
  (let [shown (site/open "/contas"
                         (merge sample/accounts
                                (site/gives "POST /accounts"
                                            (site/json {:id "new"}))))
        form  (site/dialog "Nova conta")
        field (field-of form)]
    (site/click! shown (site/button "Nova conta"))
    (site/write! shown (field "Nome") "Poupança")
    (site/write! shown (field "Valor inicial") "-1.234,5")
    (site/click! shown (site/in form save))
    (site/gone shown form)
    (site/received-only shown
                        "POST /accounts"
                        {:name          "Poupança"
                         :initial_cents -123450})))

(deftest a-card-keeps-its-days
  (let [shown (site/open "/contas"
                         (merge sample/accounts
                                (site/accepts "PUT /accounts/card")))]
    (site/click! shown (site/button "Editar Cartão"))
    (site/write! shown (site/field "Dia do vencimento") "7")
    (site/click! shown save)
    (site/received-only shown
                        "PUT /accounts/card"
                        {:name          "Cartão"
                         :initial_cents 0
                         :card          {:closing_day 25
                                         :due_day     7}})))

(deftest money-moves-between-two-different-accounts
  (let [shown (site/open "/contas"
                         (merge sample/accounts
                                (site/accepts "POST /transfers")))
        form  (site/dialog "Transferir")
        field (field-of form)]
    (site/click! shown (site/button "Transferir"))
    (site/write! shown (field "Valor") "30")
    (site/choose! shown (field "De") "Banco")
    (site/choose! shown (field "Para") "Banco")
    (site/click! shown (site/in form save))
    (site/sees shown (site/in form
                              (site/text
                               "Escolha uma conta diferente da primeira.")))
    (site/untouched shown)
    (site/choose! shown (field "Para") "Carteira")
    (site/click! shown (site/in form save))
    (site/gone shown form)
    (site/received shown
                   "POST /transfers"
                   {:from         "bank"
                    :to           "wallet"
                    :amount_cents 3000})))

(deftest a-transfer-of-a-removed-account-is-corrected
  (let [shown (site/open "/contas"
                         (merge sample/accounts
                                (site/accepts "PUT /transfers/t1")))
        form  (site/dialog "Editar transferência")
        field (field-of form)]
    (site/click! shown (site/in transfers (site/button "Editar")))
    (site/chosen shown (field "De") "Antiga (excluída)")
    (site/value shown (field "Valor") "50,00")
    (site/write! shown (field "Valor") "45")
    (site/click! shown (site/in form save))
    (site/gone shown form)
    (site/received-only shown
                        "PUT /transfers/t1"
                        {:from         "old"
                         :to           "wallet"
                         :amount_cents 4500
                         :date         "2026-04-10"
                         :note         "saque"})))

(deftest each-statement-tells-how-it-is
  (let [shown (site/open "/contas"
                         (merge sample/accounts
                                (site/accepts "POST /transfers")))]
    (site/has shown (site/row "05/03/2026") "Paga")
    (site/has shown (site/row "05/04/2026") "FechadaFalta R$ 300,00")
    (site/has shown (site/row "05/05/2026") "Aberta")
    (site/has shown (site/row "05/06/2026") "Futura")
    (testing "the one that is due can be paid"
      (site/click! shown (site/button "Pagar"))
      (site/click! shown save)
      (site/received shown
                     "POST /transfers"
                     {:from         "bank"
                      :to           "card"
                      :amount_cents 30000}))))

(defn- statement
  "One closed statement, with some changes."
  [changes]
  (site/gives "GET /accounts/card/statements"
              [(site/json (merge {:closes_on       "2026-03-25"
                                  :due_on          "2026-04-05"
                                  :count           2
                                  :amount_cents    35000
                                  :remaining_cents 30000
                                  :payable_cents   30000
                                  :closed          true}
                                 changes))]))

(deftest a-payment-counts-what-is-scheduled-and-owed
  (let [shown (site/open "/contas"
                         (merge sample/accounts
                                (statement {:scheduled_cents 5000
                                            :carried_cents   7000
                                            :payable_cents   37000})))]
    (site/has shown (site/row "05/04/2026")
              "R$ 50,00 agendados"
              "Mais R$ 70,00 de antes destas faturas")
    (site/click! shown (site/button "Pagar"))
    (site/value shown (site/field "Valor") "370,00")))

(deftest a-scheduled-statement-has-nothing-to-pay
  (let [shown (site/open "/contas"
                         (merge sample/accounts
                                (statement {:remaining_cents 0
                                            :scheduled_cents 35000
                                            :payable_cents   0})))]
    (site/has shown (site/row "05/04/2026") "Pagamento agendado")
    (site/gone shown (site/button "Pagar"))))

(deftest a-statement-lists-its-entries
  (let [shown (site/open "/contas" sample/accounts)]
    (site/click! shown (site/in (site/row "05/04/2026")
                                (site/button "Lançamentos")))
    (site/sees shown (site/in (site/dialog "Lançamentos")
                              (site/row "Aluguel")))))

;; The account of an entry.

(def ^:private in-bank
  (merge sample/accounts
         (site/gives sample/april-request
                     (sample/sheet-with
                      [(sample/edited sample/rent {:account "bank"})]))
         (site/accepts "PUT /transactions/rent")))

(defn- save-rent!
  [shown]
  (site/click! shown (site/in (site/dialog "Editar lançamento") save))
  (site/received shown "PUT /transactions/rent" {:account "bank"}))

(deftest an-entry-keeps-its-account
  (let [shown (site/open "/" in-bank)]
    (site/click! shown (site/button "Editar Aluguel,"))
    (site/value shown
                (site/in (site/dialog "Editar lançamento")
                         (site/field "Conta"))
                "bank")
    (save-rent! shown))
  (testing "even when the accounts cannot be read"
    (let [shown (site/open "/"
                           (merge in-bank
                                  (site/refuses "GET /accounts" 503 "")))]
      (site/click! shown (site/button "Editar Aluguel,"))
      (save-rent! shown))))

;; Installments.

(def ^:private address "/compromissos")
(def ^:private anticipation
  "POST /installment-plans/course/anticipate?remaining=2")
(def ^:private settlement "POST /installment-plans/course/settle")

(deftest installments-tell-what-is-left-to-pay
  (let [shown (site/open address sample/commitments)]
    (site/has shown (site/row "Curso")
              "1 de 3 pagas" "maio de 2026" "R$ 666,67")
    (site/sees shown (site/text "Próximos 3 meses"))))

(deftest a-purchase-is-split
  (let [shown (site/open address
                         (merge sample/commitments
                                (site/accepts "POST /installment-plans")))
        form  (site/dialog "Nova compra parcelada")
        field (field-of form)]
    (site/click! shown (site/button "Nova compra parcelada"))
    (site/write! shown (field "Descrição") "Curso")
    (site/write! shown (field "Valor total") "1000")
    (site/write! shown (field "Parcelas") "3")
    (site/click! shown (site/in form save))
    (site/gone shown form)
    (site/received shown
                   "POST /installment-plans"
                   {:description  "Curso"
                    :amount_cents 100000
                    :installments 3
                    :date         "2026-04-01"})))

(deftest a-plan-only-changes-after-a-question
  (doseq [[action title request]
          [["Antecipar" "Antecipar parcela" anticipation]
           ["Quitar" "Quitar parcelamento" settlement]
           ["Excluir"
            "Excluir parcelamento"
            "DELETE /installment-plans/course"]]]
    (testing action
      (let [shown (site/open address
                             (merge sample/commitments
                                    (site/accepts request)))]
        (site/click! shown (site/button (str action " Curso")))
        (site/untouched shown)
        (site/click! shown (site/in (site/dialog title) (site/button action)))
        (site/gone shown (site/dialog title))
        (site/received-only shown request nil)))))

(defn- plans
  [changes]
  (site/gives "GET /installment-plans"
              (site/json
               {:plans                [(merge {:id                "course"
                                               :description       "Curso"
                                               :category          "lazer"
                                               :total_cents       100000
                                               :count             3
                                               :paid_count        1
                                               :remaining_count   2
                                               :remaining_cents   66667
                                               :next_month        "2026-05"
                                               :next_amount_cents 33333}
                                              changes)]
                :committed_cents      66667
                :committed_soon_cents 66667
                :soon_months          3})))

(deftest only-what-was-on-the-screen-is-anticipated-again
  (let [shown    (site/open address
                            (merge sample/commitments
                                   (site/refuses anticipation
                                                 502
                                                 "service_unavailable")))
        question (site/dialog "Antecipar parcela")
        confirm  (site/in question (site/button "Antecipar"))]
    (site/click! shown (site/button "Antecipar Curso"))
    ;; It was recorded, but the answer got lost.
    (site/answer! shown (plans {:paid_count        2
                                :remaining_count   1
                                :remaining_cents   33334
                                :next_month        "2026-06"
                                :next_amount_cents 33334}))
    (site/click! shown confirm)
    (site/sees shown (site/text "2 de 3 pagas"))
    (site/click! shown confirm)
    (site/received-only shown anticipation nil nil)))

(deftest a-plan-with-nothing-ahead-says-so
  (let [shown    (site/open address
                            (merge sample/commitments
                                   (site/refuses settlement
                                                 409
                                                 "nothing_ahead")))
        question (site/dialog "Quitar parcelamento")]
    (site/click! shown (site/button "Quitar Curso"))
    (site/click! shown (site/in question (site/button "Quitar")))
    (site/has shown
              (site/in question (site/alert))
              "Não há parcela futura neste parcelamento.")))

(deftest the-forecast-has-the-commitments
  (let [shown (site/open address sample/commitments)]
    (site/has shown
              (site/in (site/region "Previsão de saldo")
                       (site/row "abril de 2026"))
              "R$ 4.500,00" "R$ 5.000,00" "R$ 1.500,00")))

;; Recurring entries.

(def ^:private on-card
  (merge sample/accounts
         sample/commitments
         (site/gives "GET /accounts" (sample/answer :accounts "GET /accounts"))
         (site/gives "GET /recurring"
                     [(site/json {:id           "internet"
                                  :description  "Internet"
                                  :category     "moradia"
                                  :direction    "saida"
                                  :amount_cents 12000
                                  :note         ""
                                  :day          5
                                  :last_month   nil
                                  :account      "card"})])
         (plans {:account "card"})))

(deftest every-month-has-at-least-the-recurring-entries
  (let [shown (site/open address sample/commitments)]
    (site/sees shown (site/text "R$ 4.880,00"))
    (site/has shown (site/row "Internet") "Dia 5" "Nunca")))

(deftest each-commitment-names-its-account
  (let [shown (site/open address on-card)]
    (site/has shown (site/row "Internet") "Cartão")
    (site/has shown (site/row "Curso") "Cartão"))
  (testing "no account is called removed when they could not be read"
    (let [shown (site/open address
                           (merge on-card
                                  (site/refuses "GET /accounts"
                                                500
                                                "internal")))]
      (site/sees shown (site/row "Curso"))
      (site/gone shown (site/text "Conta excluída")))))

(deftest recurring-entries-create-the-ones-of-the-month
  (let [one   "POST /recurring/internet/apply?month=2026-04"
        all   "POST /recurring/apply?month=2026-04"
        shown (site/open address
                         (merge sample/commitments
                                (site/gives one (site/json {:created 1}))
                                (site/gives all (site/json {:created 0}))))
        none  (site/text "O mês já tinha todos os recorrentes.")]
    (site/click! shown (site/button "Lançar Internet"))
    (site/sees shown (site/text "1 lançamento criado"))
    (site/click! shown (site/button "Lançar todos no mês"))
    (site/sees shown none)
    (testing "the result is of that month"
      (site/choose! shown (site/field "Mês") "março de 2026")
      (site/gone shown none))))

(deftest a-closed-month-takes-no-recurring-entry
  (let [shown (site/open address
                         (merge sample/commitments
                                (site/refuses
                                 "POST /recurring/apply?month=2026-04"
                                 409
                                 "month_closed")))]
    (site/click! shown (site/button "Lançar todos no mês"))
    (site/has shown (site/alert) "O mês está fechado.")))

(deftest a-recurring-entry-is-changed
  (let [request "PUT /recurring/internet"
        shown   (site/open address
                           (merge sample/commitments (site/accepts request)))
        form    (site/dialog "Editar recorrente")
        field   (field-of form)]
    (site/click! shown (site/button "Editar Internet"))
    (site/value shown (field "Descrição") "Internet")
    (site/write! shown (field "Descrição") "Fibra")
    (site/write! shown (field "Valor") "99,90")
    (site/write! shown (field "Dia do mês") "31")
    (site/click! shown (site/in form save))
    (site/gone shown form)
    (site/received-only shown
                        request
                        {:description  "Fibra"
                         :category     "moradia"
                         :direction    "saida"
                         :amount_cents 9990
                         :note         ""
                         :day          31})))

(deftest a-recurring-entry-is-deleted-after-a-question
  (let [request "DELETE /recurring/internet"
        shown   (site/open address
                           (merge sample/commitments (site/accepts request)))]
    (site/click! shown (site/button "Excluir Internet"))
    (site/untouched shown)
    (site/click! shown
                 (site/in (site/dialog "Excluir recorrente") delete))
    (site/received-only shown request nil)))
