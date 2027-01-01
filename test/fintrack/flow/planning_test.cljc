(ns fintrack.flow.planning-test
  "Goals, budgets and decisions that a person is trying out."
  (:require
   [clojure.test :refer [deftest is testing]]
   [fintrack.testing.sample :as sample]
   [fintrack.testing.site :as site]))

(def ^:private save (site/button "Salvar"))

(defn- field-of
  [place]
  #(site/in place (site/field %)))

;; Goals.

(def ^:private trip (site/article "Viagem"))
(def ^:private changing "PUT /goals/trip")
(def ^:private editing (site/dialog "Editar meta"))
(def ^:private future-problem "Escolha o mês atual ou um futuro.")

(deftest each-goal-tells-how-it-is-going
  (let [shown (site/open "/metas" sample/goals)]
    (site/has shown trip
              "Em risco"
              "R$ 600,00 de R$ 6.000,00"
              "10%"
              "dezembro de 2027"
              "março de 2029")))

(deftest a-goal-needs-no-deadline
  (let [shown (site/open "/metas"
                         (sample/goals-with {:deadline        nil
                                             :projected_month nil
                                             :monthly_cents   0}))]
    (site/has shown trip "Sem prazo" "Indefinida")
    (site/has-not shown trip "Aporte necessário")))

(deftest a-completed-goal-takes-no-money
  (let [shown (site/open "/metas"
                         (sample/goals-with {:status          "completed"
                                             :remaining_cents 0}))]
    (site/sees shown trip)
    (site/gone shown (site/button "Aportar Viagem"))))

(deftest empty-amounts-of-a-new-goal-are-zero
  (let [shown (site/open "/metas"
                         (merge sample/goals
                                (site/gives "POST /goals" sample/goal)))
        form  (site/dialog "Nova meta")
        field (field-of form)]
    (site/click! shown (site/button "Nova meta"))
    (site/write! shown (field "Nome") "Reserva")
    (site/write! shown (field "Valor alvo") "muito")
    (site/click! shown (site/in form save))
    (site/invalid shown (field "Valor alvo"))
    (site/write! shown (field "Valor alvo") "10.000")
    (site/click! shown (site/in form save))
    (site/gone shown form)
    (site/received-only shown
                        "POST /goals"
                        {:name          "Reserva"
                         :kind          "reserva"
                         :target_cents  1000000
                         :saved_cents   0
                         :monthly_cents 0})))

(deftest a-change-tells-which-saved-amount-was-seen
  (let [shown (site/open "/metas"
                         (merge sample/goals
                                (site/refuses changing 409 "goal_changed")))
        plan  {:name             "Viagem"
               :kind             "compra"
               :target_cents     600000
               :saved_cents      60000
               :seen_saved_cents 60000
               :monthly_cents    20000
               :deadline         "2027-12"}]
    (site/click! shown (site/button "Editar Viagem"))
    ;; Another tab puts money in the goal.
    (site/answer! shown
                  (select-keys (sample/goals-with {:saved_cents 90000})
                               ["GET /goals"]))
    (site/click! shown (site/in editing save))
    (site/has shown
              (site/in editing (site/alert))
              "O valor guardado mudou")
    (site/has shown trip "R$ 900,00")
    (site/click! shown (site/in editing save))
    (site/received-only shown changing plan plan)))

(deftest a-wrong-plan-is-explained
  (let [shown (site/open "/metas"
                         (merge sample/goals
                                (site/refuses changing
                                              422
                                              "invalid_value"
                                              :fields ["deadline"])))]
    (site/click! shown (site/button "Editar Viagem"))
    (site/click! shown (site/in editing save))
    (site/sees shown (site/text future-problem))))

(deftest a-contribution-is-taken-back-after-a-question
  (let [shown (site/open "/metas"
                         (merge sample/goals
                                (site/accepts
                                 "DELETE /goals/trip/contributions/second")))]
    (site/click! shown (site/button "Aportes de Viagem"))
    (site/click! shown
                 (site/button "Excluir o aporte de R$ 50,00, 10/04/2026"))
    (site/untouched shown)
    (site/answer! shown
                  (site/gives "GET /goals/trip/contributions"
                              [(site/json {:id           "first"
                                           :amount_cents 20000
                                           :date         "2026-03-10"})]))
    (site/click! shown (site/in (site/dialog "Excluir aporte")
                                (site/button "Excluir")))
    (site/gone shown (site/row "10/04/2026"))
    (site/sees shown (site/row "10/03/2026"))))

(deftest a-failed-contribution-is-sent-again-with-the-same-identifier
  (let [shown (site/open "/metas" sample/goals)
        form  (site/dialog "Aportar em Viagem")]
    (site/click! shown (site/button "Aportar Viagem"))
    (site/value shown (site/in form (site/field "Valor")) "200,00")
    (dotimes [_ 2]
      (site/click! shown (site/in form save))
      (site/sees shown (site/in form (site/alert))))
    (let [attempts (filter #(= :put (:method %)) (:sent @shown))]
      (is (= 2 (count attempts)))
      (is (apply = (map :request attempts))))))

(deftest goals-come-from-a-file-once-every-line-is-right
  (let [request "POST /goals/file"
        shown   (site/open "/metas"
                           (merge sample/goals
                                  (site/refuses
                                   request
                                   422
                                   "invalid_value"
                                   :lines [{:sheet  "Metas"
                                            :line   4
                                            :column "Valor alvo"}
                                           {:sheet  "Envelopes"
                                            :line   9
                                            :column "Mês"}])))
        deliver-file (site/button "Enviar")]
    (site/click! shown (site/button "Importar planilha"))
    (site/disabled shown deliver-file)
    (site/attach! shown (site/field "Arquivo") ["metas.xlsx"])
    (site/click! shown deliver-file)
    (site/has shown (site/alert)
              "Metas · linha 4 · Valor alvo"
              "Envelopes · linha 9 · Mês")
    (site/answer! shown (site/accepts request))
    (site/click! shown deliver-file)
    (site/gone shown (site/dialog "Importar metas e envelopes"))))

(deftest goals-are-saved-in-a-file
  (let [shown  (site/open "/metas"
                          (merge sample/goals
                                 (site/gives "GET /goals/file" nil)))
        export (site/button "Exportar Excel")]
    (site/click! shown export)
    (site/sees shown export)
    (is (= ["metas.xlsx"] (site/saved-files shown)))))

;; Budgets.

(def ^:private limit (site/field "Limite do mês"))

(deftest a-budget-tells-what-is-left
  (let [shown (site/open "/metas" sample/goals)]
    (site/has shown (site/row "Moradia") "-R$ 100,00" "107,1%")
    (site/has shown (site/row "Lazer") "—")
    (site/sees shown (site/text "R$ 25,00"))))

(deftest a-limit-is-chosen-beside-what-is-usually-spent
  (let [shown (site/open "/metas" sample/goals)]
    (site/click! shown (site/button "Definir Moradia"))
    (site/has shown
              (site/dialog "Limite de Moradia")
              "costuma gastar R$ 1.234,56")
    (site/click! shown (site/button "Cancelar"))
    (site/click! shown (site/button "Definir Lazer"))
    (site/has-not shown (site/dialog "Limite de Lazer") "costuma gastar")))

(deftest a-limit-is-set
  (doseq [[written cents] [["1.500" 150000] ["" 0]]]
    (testing (pr-str written)
      (let [request "PUT /budgets/2026-04/moradia"
            shown   (site/open "/metas"
                               (merge sample/goals (site/accepts request)))]
        (site/click! shown (site/button "Definir Moradia"))
        (site/value shown limit "1.400,00")
        (site/write! shown limit written)
        (site/click! shown save)
        (site/received-only shown request {:limit_cents cents})))))

(deftest nothing-to-copy-is-about-one-month
  (let [shown (site/open "/metas"
                         (merge sample/goals
                                (site/refuses "POST /budgets/2026-04/copy"
                                              409
                                              "nothing_to_copy")))]
    (site/click! shown (site/button "Copiar limites anteriores"))
    (site/has shown (site/alert) "Nenhum mês anterior")
    (site/choose! shown (site/field "Mês") "março de 2026")
    (site/gone shown (site/alert))))

;; Decisions.

(def ^:private simulate "POST /months/simulation")
(def ^:private outcome (site/region "Resultado"))
(def ^:private try-out (site/button "Simular"))
(def ^:private no-changes
  (site/text (str "Nenhuma mudança ainda. O resultado abaixo é o que já está a "
                  "caminho.")))

(defn- buy-phone!
  [shown]
  (let [form  (site/dialog "Comprar algo")
        field (field-of form)]
    (site/click! shown (site/button "Comprar algo"))
    (site/write! shown (field "Descrição") "Celular")
    (site/write! shown (field "Valor") "3000")
    (site/write! shown (field "Parcelas") "12")
    (site/click! shown (site/in form try-out))
    (site/gone shown form)))

(defn- type-living!
  [shown amount]
  (let [form (site/dialog "Gasto do dia a dia")]
    (site/click! shown (site/button "Mudar"))
    (site/write! shown (site/in form (site/field "Valor")) amount)
    (site/click! shown (site/in form try-out))
    (site/gone shown form)))

(deftest what-is-on-its-way-is-shown-before-any-change
  (let [shown (site/open "/e-se" sample/simulation)]
    (site/has shown (site/in outcome (site/row "Menor saldo")) "R$ 1.000,00")
    (site/sees shown no-changes)
    (site/received-only shown
                        simulate
                        {:months      12
                         :purchases   []
                         :monthly     []
                         :recurring   []
                         :settlements []})))

(deftest a-purchase-changes-the-future
  (let [shown (site/open "/e-se" sample/simulation)]
    (buy-phone! shown)
    (site/sees shown (site/text "Celular"))
    (site/has shown
              (site/in outcome (site/row "Fica no vermelho em"))
              "Nunca maio de 2026")
    (site/sees shown (site/row "Cartão 05/05/2026 R$ 70,00 R$ 320,00"))
    (site/sees shown (site/text (str "A sobra não cobre esse valor: as metas "
                                     "atrasam.")))
    (site/received shown
                   simulate
                   {:purchases [{:amount_cents 300000
                                 :installments 12
                                 :date         site/today}]})))

(deftest an-empty-amount-ends-a-recurring-entry
  (let [shown (site/open "/e-se" sample/simulation)
        title "Mudar um recorrente"]
    (site/click! shown (site/button title))
    (site/click! shown (site/in (site/dialog title) try-out))
    (site/sees shown (site/text "Acaba em"))
    (site/received shown simulate {:recurring [{:amount_cents 0}]})))

(deftest a-plan-has-one-settlement
  (let [shown (site/open "/e-se" sample/simulation)
        title "Quitar parcelamento"
        form  (site/dialog title)]
    (doseq [amount ["100" "90"]]
      (site/click! shown (site/button title))
      (site/write! shown
                   (site/in form (site/field "Valor para quitar"))
                   amount)
      (site/click! shown (site/in form try-out))
      (site/gone shown form))
    (site/received shown simulate {:settlements [{:amount_cents 9000}]})))

(deftest months-are-in-order-and-in-the-future
  (let [shown (site/open "/e-se" sample/simulation)
        title "Novo ganho ou gasto"
        form  (site/dialog title)
        field (field-of form)]
    (site/click! shown (site/button title))
    (site/write! shown (field "Descrição") "Freela")
    (site/write! shown (field "Valor") "500")
    (site/write! shown (field "Último mês") "2020-01")
    (site/click! shown (site/in form try-out))
    (site/invalid shown (field "Último mês"))
    (site/write! shown (field "A partir de") "2020-01")
    (site/write! shown (field "Último mês") "2020-02")
    (site/click! shown (site/in form try-out))
    (site/invalid shown (field "A partir de"))))

(deftest the-daily-spending-changes-and-comes-back
  (let [shown (site/open "/e-se" sample/simulation)]
    (type-living! shown "50")
    (site/received shown simulate {:living_cents 5000})
    (type-living! shown "")
    (site/sees shown no-changes)))

(deftest a-change-that-no-longer-applies-is-marked
  (let [shown (site/open "/e-se"
                         (merge sample/simulation
                                (site/refuses simulate
                                              422
                                              "invalid_value"
                                              :fields ["purchases[0]"])))]
    (buy-phone! shown)
    (site/sees shown (site/text "Não vale mais. Tire para ver o resultado."))
    (site/answer! shown sample/simulation)
    (site/click! shown (site/button "Tirar Celular"))
    (site/sees shown outcome)
    (site/sees shown no-changes)))
