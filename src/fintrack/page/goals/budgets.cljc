(ns fintrack.page.goals.budgets
  "How much each category may take from a month, and how much it already took."
  (:require
   [fintrack.server.budgets :as budgets]
   [fintrack.state.query :as query]
   [fintrack.state.window :as window]
   [fintrack.ui.button :as button]
   [fintrack.ui.field :as field]
   [fintrack.ui.figures :as figures]
   [fintrack.ui.names :as names]
   [fintrack.ui.table :as table]
   [fintrack.ui.typed :as typed]
   [fintrack.ui.window :as form]
   [fintrack.ui.words :as words]
   [fintrack.value.cents :as cents]
   [fintrack.value.share :as share]))

(defn- totals
  [{:keys [limit-cents spent-cents remaining-cents unplanned-cents]}]
  (figures/row "Total dos envelopes"
               ["Disponível" (cents/display remaining-cents)]
               ["Limite total" (cents/display limit-cents)]
               ["Gasto" (cents/display spent-cents)]
               ["Fora dos envelopes" (cents/display unplanned-cents)]))

(defn- named
  [{:keys [category status]}]
  (list (str (:icon category) " " (:label category))
        [:span {:class (if (= :over status) "budget-over" "table-detail")}
         (names/budget-status->name status)]))

(defn- when-limited
  "A category without a limit has nothing to compare with."
  [written]
  (fn [{:keys [status]
        :as   budget}]
    (if (= :unlimited status)
      words/nothing
      (written budget))))

(defn view
  "Draws the budgets.
   - month: the month
   - found: the budgets of the month"
  [month found]
  (let [{:keys [summary]} found]
    (list
     (when (pos? (:limit-cents summary))
       (totals summary))
     (table/stacked
      (comp :id :category)
      [(table/text (field/label-of :category) named)
       (table/number "Limite"
                     (when-limited (comp cents/display :limit-cents)))
       (table/number "Gasto" (comp cents/display :spent-cents))
       (table/number "Disponível"
                     (when-limited (comp cents/display :remaining-cents)))
       (table/number "Usado" (when-limited (comp share/display :used-bp)))
       (table/actions
        (fn [budget]
          (button/quiet "Definir"
                        (get-in budget [:category :label])
                        [:window/open {:kind   :budget
                                       :month  month
                                       :budget budget}])))]
      (:budgets found)))))

(defn- usual-note
  "What the person usually spends helps to choose a limit."
  [state {:keys [month budget]}]
  (let [{:keys [months categories]} (query/loaded state [:usual month])
        category                    (get-in budget [:category :id])
        average                     (:average-cents
                                     (first (filter #(= category (:category %))
                                                    categories)))]
    (when average
      (if (= 1 months)
        (str "No mês anterior com gastos, foram "
             (cents/display average)
             ".")
        (str "Você costuma gastar "
             (cents/display average)
             " por mês (média de "
             months
             " meses).")))))

(def windows
  "The form of a limit."
  {:budget
   {:title  (fn [_ {:keys [budget]}]
              (str "Limite de " (get-in budget [:category :label])))

    :needs  (fn [_ {:keys [month]}]
              [[:usual month]])

    :notes  (fn [state shown]
              (filter some?
                      [(usual-note state shown)
                       "Deixe vazio para tirar o limite."]))

    :fields (fn [_ {:keys [budget]} refused]
              (let [{:keys [limit-cents]} budget]
                (field/amount (assoc (field/named :limit-cents refused)
                                     :required?
                                     false)
                              (when (pos? limit-cents)
                                limit-cents))))

    :submit (fn [state {:keys [month budget]
                        :as   shown} written]
              (form/submit-checked
               state
               shown
               (typed/values written {:limit-cents typed/amount-or-zero})
               #(window/submit %1
                               shown
                               (budgets/limiting month
                                                 (get-in budget [:category :id])
                                                 (:limit-cents %2)))))}})
