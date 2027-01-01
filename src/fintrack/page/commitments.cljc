(ns fintrack.page.commitments
  "What a person already owes: purchases split over months, entries that repeat,
   and how the next months end because of them."
  (:require
   [fintrack.part.recurring-form :as recurring-form]
   [fintrack.server.plans :as plans]
   [fintrack.server.recurring :as recurring]
   [fintrack.state.effect :as effect]
   [fintrack.state.months :as months]
   [fintrack.state.query :as query]
   [fintrack.state.task :as task]
   [fintrack.state.window :as window]
   [fintrack.ui.button :as button]
   [fintrack.ui.field :as field]
   [fintrack.ui.figures :as figures]
   [fintrack.ui.months :as month-choice]
   [fintrack.ui.movement :as movement]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.ui.typed :as typed]
   [fintrack.ui.window :as form]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]))

(def ^:private applying
  "The task that creates the recurring entries of the month."
  [:commitments :applying])

(def ^:private fewest-installments 2)

(def ^:private most-installments 120)

;; Purchases in installments.

(defn- plan-actions
  [{:keys [id description]
    :as   plan}]
  (map (fn [[label question]]
         (button/quiet label
                       description
                       [:window/open (assoc question :kind :question)]))
       [["Antecipar"
         {:title   "Antecipar parcela"
          :text    (str "Trazer a próxima parcela de “"
                        description
                        "” para hoje?")
          :confirm "Antecipar"
          :request (plans/anticipating plan)}]
        ["Quitar"
         {:title   "Quitar parcelamento"
          :text    (str "Lançar hoje tudo o que falta de “"
                        description
                        "”? Não dá para desfazer.")
          :confirm "Quitar"
          :request (plans/settling id)}]
        [words/delete
         {:title   "Excluir parcelamento"
          :text    (str "Excluir “"
                        description
                        "” e as suas parcelas? Não dá para desfazer.")
          :confirm words/delete
          :request (plans/removing id)}]]))

(defn- categorized
  [state {:keys [category account]}]
  (list (names/category (query/loaded state [:categories]) category)
        (names/account-detail state account)))

(defn- plan-table
  [state known]
  (table/stacked
   :id
   [(table/words (field/label-of :description) :description)
    (table/text (field/label-of :category) #(categorized state %))
    (table/muted (field/label-of :installments)
                 #(str (:paid-count %) " de " (:count %) " pagas"))
    (table/text "Próxima"
                (fn [{:keys [next-amount-cents next-month]}]
                  (list (cents/display next-amount-cents)
                        (page/detail (calendar/display-month next-month)))))
    (table/number "Restante"
                  (fn [{:keys [remaining-cents total-cents]}]
                    (list (cents/display remaining-cents)
                          (page/detail (cents/display total-cents)))))
    (table/actions plan-actions)]
   known))

(defn- plans-content
  [state {:keys [committed-cents committed-soon-cents soon-months]
          :as   known}]
  (if (empty? (:plans known))
    (page/nothing "Nenhum parcelamento em aberto.")
    [:div.stack
     (figures/row "Total comprometido"
                  ["Falta pagar" (cents/display committed-cents)]
                  [(str "Próximos " soon-months " meses")
                   (cents/display committed-soon-cents)])
     (plan-table state (:plans known))]))

(defn- plans-panel
  [state month]
  (page/panel {:title   "Parcelamentos"
               :actions [(button/secondary "Nova compra parcelada"
                                           [:commitments/add-purchase
                                            month])]}
              (page/loaded (query/remote state [:plans])
                           #(plans-content state %))))

(def ^:private purchase-window
  {:title  "Nova compra parcelada"

   :needs  (constantly [[:categories] [:accounts]])

   :fields (fn [state shown refused]
             (movement/view
              state
              shown
              refused
              {:amount-label "Valor total"
               :moment       (list
                              (field/number (field/named :installments refused)
                                            {:initial fewest-installments
                                             :min     fewest-installments
                                             :max     most-installments})
                              (field/day (assoc (field/named :date refused)
                                                :label
                                                "Primeira parcela")
                                         (:date shown)))}))

   :submit (fn [state shown written]
             (form/submit-checked
              state
              shown
              (typed/values written
                            (assoc movement/readers
                                   :date typed/day
                                   :installments typed/whole))
              (fn [checked found]
                (window/submit checked
                               shown
                               (plans/creating (:id shown)
                                               (:installments found)
                                               (dissoc found
                                                       :installments))))))})

;; What repeats.

(defn- every-month
  [{:keys [balance-cents income-cents expense-cents]}]
  (figures/row "Todo mês"
               ["Sobra por mês" (cents/display balance-cents)]
               ["Entra por mês" (cents/display income-cents)]
               ["Sai por mês" (cents/display expense-cents)]))

(defn- recurring-actions
  [month
   running?
   {:keys [id description]
    :as   known}]
  (list
   (button/view {:kind      :quiet
                 :label     "Lançar"
                 :about     description
                 :disabled? running?
                 :action    [:commitments/apply month id]})
   (button/quiet words/edit
                 description
                 [:window/open (recurring-form/opening known)])
   (button/quiet words/delete
                 description
                 [:window/open
                  {:kind    :question
                   :title   "Excluir recorrente"
                   :text    (str "Excluir “"
                                 description
                                 "”? Os lançamentos já criados continuam.")
                   :confirm words/delete
                   :request (recurring/removing id)}])))

(defn- recurring-table
  [state
   month
   known]
  (let [running? (task/running? state applying)]
    (table/stacked
     :id
     [(table/words (field/label-of :description)
                   (fn [{:keys [description note]}]
                     (list description
                           (when (not= "" note)
                             (page/detail note)))))
      (table/text (field/label-of :category) #(categorized state %))
      (table/muted (field/label-of :day) #(str "Dia " (:day %)))
      (table/muted (field/label-of :last-month)
                   #(if-let [last-month (:last-month %)]
                      (calendar/display-month last-month)
                      "Nunca"))
      (table/number (field/label-of :amount-cents) names/amount)
      (table/actions #(recurring-actions month running? %))]
     known)))

(defn- applied-text
  [howmany]
  (cond
    (zero? howmany) "O mês já tinha todos os recorrentes."
    (= 1 howmany)   "1 lançamento criado."
    :else           (str howmany " lançamentos criados.")))

(defn- recurring-panel
  [state month]
  (page/panel
   {:title   "Recorrentes"
    :actions [[:output (some-> (get-in state [:page :applied]) applied-text)]
              (button/view {:kind      :secondary
                            :label     "Lançar todos no mês"
                            :disabled? (task/running? state applying)
                            :action    [:commitments/apply month nil]})
              (button/secondary "Novo recorrente"
                                [:window/open
                                 (recurring-form/opening nil)])]}
   (page/failure (task/failure state applying))
   (page/loaded (query/remote state [:recurring])
                (fn [known]
                  (if (empty? known)
                    (page/nothing "Nenhum lançamento recorrente.")
                    (list
                     (page/loaded (query/remote state [:recurring-summary])
                                  every-month)
                     (recurring-table state month known)))))))

(defn- start-applying
  [state
   month
   id]
  (task/run (update state :page dissoc :applied)
            applying
            {:request  (if id
                         (recurring/applying-one month id)
                         (recurring/applying-all month))
             :changes? true
             :done     [:commitments/applied]}))

;; The next months.

(defn- forecast-table
  [{:keys [months]}]
  (table/stacked
   :month
   [(table/heading words/month (comp calendar/display-month :month))
    ;; First, so that a phone shows it without scrolling.
    (table/number "Saldo final" (comp cents/display :accumulated-cents))
    (table/number "Entradas" (comp cents/display :income-cents :summary))
    (table/number "Saídas" (comp cents/display :expense-cents :summary))]
   months))

(defn- forecast-panel
  [state]
  (page/panel {:title "Previsão de saldo"}
              [:p.explanation
               (str "Conta o valor inicial das contas, o que já está lançado, "
                    "as parcelas e os recorrentes. Gasto do dia a dia que "
                    "ainda não aconteceu não entra.")]
              (page/loaded (query/remote state [:forecast]) forecast-table)))

(defn- view
  [state]
  (page/loaded
   (query/together {:shown      (months/shown state)
                    :categories (query/remote state [:categories])})
   (fn [{:keys [shown]}]
     (list
      (page/heading "Compromissos" (month-choice/picker shown))
      (plans-panel state (:month shown))
      (recurring-panel state (:month shown))
      (forecast-panel state)))))

(defn- forget-applied
  "It was about the other month."
  [state]
  (-> state
      (task/clear applying)
      (update :page dissoc :applied)))

(def page
  "The description of the page."
  {:needs  (constantly [[:months]
                        [:categories]
                        [:accounts]
                        [:plans]
                        [:recurring]
                        [:recurring-summary]
                        [:forecast]])
   :follow #(months/follow % forget-applied)
   :view   view})

(def windows
  "The windows of the page."
  {:purchase  purchase-window
   :recurring recurring-form/window})

(def handlers
  "What the page does for each action."
  {:commitments/add-purchase (fn [state month]
                               (window/open state
                                            {:kind :purchase
                                             :date (field/first-day-of
                                                    (effect/today state)
                                                    month)}))
   :commitments/apply        start-applying
   :commitments/applied      (fn [state {:keys [created]}]
                               (assoc-in state [:page :applied] created))})
