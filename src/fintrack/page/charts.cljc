(ns fintrack.page.charts
  "The drawings of a month."
  (:require
   [fintrack.server.entries :as entries]
   [fintrack.state.months :as months]
   [fintrack.state.query :as query]
   [fintrack.ui.chart :as chart]
   [fintrack.ui.field :as field]
   [fintrack.ui.figures :as figures]
   [fintrack.ui.months :as month-choice]
   [fintrack.ui.page :as page]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]
   [fintrack.value.share :as share]))

(defn- queries-of
  [month]
  {:categories [:categories]
   :sheet      [:sheet {:month  month
                        :filter entries/everything}]})

(defn- needs
  [state]
  (let [{:keys [month]} (months/known state)]
    (cond-> [[:months] [:categories]]
      month (into (vals (queries-of month))))))

(defn- balance-line
  [balance]
  {:label  "Saldo"
   :moment (field/label-of :date)
   :points (mapv (fn [{:keys [date balance-cents]}]
                   {:position     (calendar/position date)
                    :amount-cents balance-cents
                    :label        (calendar/display-day date)})
                 balance)})

(defn- flow-bars
  [{:keys [income-cents expense-cents]}]
  (let [largest (max income-cents expense-cents)]
    (map (fn [[label amount]]
           {:id       label
            :label    label
            :value    (cents/display amount)
            :share-bp (share/of-largest largest amount)})
         [["Entradas" income-cents]
          ["Saídas" expense-cents]])))

(defn- charts
  [state {:keys [categories sheet]}]
  (let [{:keys [balance spending summary]} sheet]
    (if (zero? (:count sheet))
      (page/nothing "Adicione lançamentos para ver os gráficos.")
      (list
       (page/panel {:title "Evolução do saldo"}
                   (chart/view state :balance (balance-line balance)))
       (page/panel {:title "Gastos por categoria"}
                   (if (empty? spending)
                     (page/nothing "Nenhuma saída neste mês.")
                     (figures/bars nil
                                   (figures/spending-bars categories
                                                          spending))))
       (page/panel {:title "Entradas e saídas"}
                   (figures/bars nil (flow-bars summary)))))))

(defn- view
  [state]
  (page/loaded (months/shown state)
               (fn [shown]
                 (list
                  (page/heading "Gráficos" (month-choice/picker shown))
                  (page/loaded (query/all state (queries-of (:month shown)))
                               #(charts state %))))))

(def page
  "The description of the page."
  {:needs needs
   :view  view})
