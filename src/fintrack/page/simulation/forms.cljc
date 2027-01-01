(ns fintrack.page.simulation.forms
  "The forms of the decisions that a person can try out. Nothing is sent
   anywhere: a decision only joins the ones that are already there."
  (:require
   [fintrack.server.entries :as entries]
   [fintrack.state.decisions :as decisions]
   [fintrack.state.effect :as effect]
   [fintrack.state.query :as query]
   [fintrack.state.window :as window]
   [fintrack.ui.field :as field]
   [fintrack.ui.names :as names]
   [fintrack.ui.typed :as typed]
   [fintrack.ui.window :as form]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]))

(def purchase-title "Of something new, now or in parts." "Comprar algo")

(def monthly-title
  "Of money that would come in or go out every month."
  "Novo ganho ou gasto")

(def recurring-title
  "Of another amount for what repeats."
  "Mudar um recorrente")

(def settlement-title "Of paying a plan at once." "Quitar parcelamento")

(def ^:private confirm "Simular")

(def ^:private label-limit 100)

(def ^:private most-installments 120)

(defn- current-month
  [state]
  (calendar/month-of (effect/today state)))

(defn- label-field
  [refused]
  (field/text (field/named :description refused) nil label-limit))

(defn- explained
  [field-name
   refused
   note]
  (assoc (field/named field-name refused) :note note))

(defn- optional
  [settings]
  (assoc settings :required? false))

(defn- joining
  "Returns what a form does with what was typed: its decision joins the others.
   The function returns the label and the change of the decision."
  [decided]
  (fn [state found]
    (let [[label change] (decided found)]
      (update state :decisions decisions/with-change label change))))

(defn- submit
  [state
   shown
   checked
   decide]
  (form/submit-checked state
                       shown
                       checked
                       #(window/close (decide %1 %2) (:id shown))))

;; Something new, at once or in installments.

(defn- purchase-fields
  [state
   _
   refused]
  (let [today (effect/today state)]
    (list
     (label-field refused)
     (field/amount (field/named :amount-cents refused) nil)
     (field/number (explained :installments refused "1 é à vista.")
                   {:initial 1
                    :min     1
                    :max     most-installments})
     (field/input (field/named :date refused)
                  {:type          "date"
                   :min           today
                   :default-value today})
     (field/account refused (query/loaded state [:accounts]) nil))))

(defn- submit-purchase
  [state
   shown
   written]
  (submit state
          shown
          (typed/values written
                        (cond-> {:description  typed/text
                                 :amount-cents typed/amount
                                 :installments typed/whole
                                 :date         typed/day}
                          (typed/present? written :account)
                          (assoc :account typed/optional-text)))
          (joining (juxt :description
                         #(assoc (dissoc % :description)
                                 :kind :purchase)))))

;; What would happen every month.

(defn- monthly-fields
  [state
   _
   refused]
  (list
   (label-field refused)
   (field/choice (field/named :direction refused)
                 (entries/direction->code (first entries/directions))
                 (map (fn [direction]
                        {:value (entries/direction->code direction)
                         :label (names/direction->name direction)})
                      entries/directions))
   (field/amount (field/named :amount-cents refused) nil)
   (field/month (field/named :first-month refused) (current-month state))
   (field/month (optional (explained :last-month
                                     refused
                                     "Vazio para não acabar."))
                nil)))

(defn- in-order
  "Refuses a start that has passed, and an end before the start."
  [current {:keys [value]
            :as   checked}]
  (let [{:keys [first-month last-month]} value]
    (cond
      (nil? value)
      checked

      (calendar/before? first-month current)
      (typed/refuse :first-month)

      (and last-month (calendar/before? last-month first-month))
      (typed/refuse :last-month)

      :else
      checked)))

(defn- monthly-change
  [{:keys [direction amount-cents first-month last-month]}]
  {:kind         :monthly
   :direction    direction
   :amount-cents amount-cents
   :from         first-month
   :until        last-month})

(defn- submit-monthly
  [state
   shown
   written]
  (submit state
          shown
          (in-order (current-month state)
                    (typed/values written
                                  {:description  typed/text
                                   :direction    (typed/one-of
                                                  entries/direction->code)
                                   :amount-cents typed/amount
                                   :first-month  typed/month
                                   :last-month   typed/optional-month}))
          (joining (juxt :description monthly-change))))

;; What is already there.

(defn- labels-of
  "The label of each thing that a form offers, by its identifier."
  [known]
  (into {} (map (juxt :id :description)) known))

(defn- known-id
  "Returns the reader of a choice between known things."
  [id->label]
  #(if (contains? id->label %) % typed/wrong))

(defn- recurring-fields
  [state
   _
   refused]
  (list
   (field/choice (field/named :recurring refused)
                 nil
                 (map (fn [{:keys [id description amount-cents]}]
                        {:value id
                         :label (str description
                                     " · "
                                     (cents/display amount-cents))})
                      (query/loaded state [:recurring])))
   (field/amount (optional (assoc (explained :amount-cents
                                             refused
                                             "Vazio para cancelar.")
                                  :label
                                  "Novo valor"))
                 nil)
   (field/month (field/named :first-month refused) (current-month state))))

(defn- submit-recurring
  [state
   shown
   written]
  (let [id->label (labels-of (query/loaded state [:recurring]))]
    (submit state
            shown
            (typed/values written
                          {:recurring    (known-id id->label)
                           :amount-cents typed/amount-or-zero
                           :first-month  typed/month})
            (joining (juxt (comp id->label :recurring)
                           (fn [{:keys [recurring amount-cents first-month]}]
                             {:kind         :recurring
                              :id           recurring
                              :amount-cents amount-cents
                              :from         first-month}))))))

(defn- settlement-fields
  [state
   _
   refused]
  (list
   (field/choice (field/named :plan refused)
                 nil
                 (map (fn [{:keys [id description remaining-cents]}]
                        {:value id
                         :label (str description
                                     " · faltam "
                                     (cents/display remaining-cents))})
                      (:plans (query/loaded state [:plans]))))
   (field/amount (assoc (explained :amount-cents
                                   refused
                                   (str "O que pedem hoje pelo que falta, já "
                                        "com o desconto."))
                        :label
                        "Valor para quitar")
                 nil)))

(defn- submit-settlement
  [state
   shown
   written]
  (let [id->label (labels-of (:plans (query/loaded state [:plans])))]
    (submit state
            shown
            (typed/values written
                          {:plan         (known-id id->label)
                           :amount-cents typed/amount})
            (joining (juxt (comp id->label :plan)
                           (fn [{:keys [plan amount-cents]}]
                             {:kind         :settlement
                              :plan-id      plan
                              :amount-cents amount-cents}))))))

;; What a person spends day by day.

(defn- read-living
  "An empty field goes back to the average, and zero is an amount like any
   other."
  [written]
  (when-not (= "" written)
    (typed/amount-or-zero written)))

(defn- submit-living
  [state
   shown
   written]
  (submit state
          shown
          (typed/values written {:amount-cents read-living})
          #(assoc-in %1 [:decisions :living-cents] (:amount-cents %2))))

(def windows
  "The form of each decision."
  {:decide-purchase   {:title   purchase-title
                       :confirm confirm
                       :needs   (constantly [[:accounts]])
                       :fields  purchase-fields
                       :submit  submit-purchase}
   :decide-monthly    {:title   monthly-title
                       :confirm confirm
                       :fields  monthly-fields
                       :submit  submit-monthly}
   :decide-recurring  {:title   recurring-title
                       :confirm confirm
                       :needs   (constantly [[:recurring]])
                       :fields  recurring-fields
                       :submit  submit-recurring}
   :decide-settlement {:title   settlement-title
                       :confirm confirm
                       :needs   (constantly [[:plans]])
                       :fields  settlement-fields
                       :submit  submit-settlement}
   :decide-living     {:title   "Gasto do dia a dia"
                       :confirm confirm
                       :fields  (fn [_ {:keys [living-cents]} refused]
                                  (field/amount
                                   (optional
                                    (explained
                                     :amount-cents
                                     refused
                                     (str "Sem parcelas e recorrentes, que já "
                                          "entram na conta. Vazio para usar a "
                                          "média dos últimos 3 meses.")))
                                   living-cents))
                       :submit  submit-living}})
