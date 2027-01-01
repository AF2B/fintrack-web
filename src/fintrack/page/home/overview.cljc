(ns fintrack.page.home.overview
  "The numbers of a month, and what in it deserves attention."
  (:require
   [fintrack.route :as route]
   [fintrack.ui.field :as field]
   [fintrack.ui.figures :as figures]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]
   [fintrack.value.share :as share]))

(def ^:private highlighted-categories 3)

(def ^:private highlighted-changes 5)

(defn figures
  "Draws the numbers of a month.
   - summary: what it adds up to"
  [summary]
  (let [{:keys [balance-cents
                income-cents
                expense-cents
                spending-rate-bp]} summary]
    (figures/row "Resumo do mês"
                 ["Saldo" (cents/display balance-cents)]
                 ["Entradas" (cents/display income-cents)]
                 ["Saídas" (cents/display expense-cents)]
                 ["Renda gasta" (if (zero? income-cents)
                                  words/nothing
                                  (share/display spending-rate-bp))])))

(defn spending
  "Draws the categories that took the most money.
   - action: shows the entries of a category, which it receives
   - categories: the categories
   - spent: what went to each one, the largest first"
  [action
   categories
   spent]
  (page/panel {:title "Para onde foi"}
              (if (empty? spent)
                (page/nothing "Nenhuma saída neste mês.")
                (figures/bars action
                              (figures/spending-bars
                               categories
                               (take highlighted-categories spent))))))

(def ^:private status->pressing?
  {:unlimited false
   :within    false
   :close     true
   :over      true})

(defn pressure
  "Draws the budgets that are almost gone, or already passed. Silent when there
   is none.
   - action: shows the entries of a category, which it receives
   - remote: the budgets, in their situation"
  [action remote]
  (let [pressing #(filter (comp status->pressing? :status) (:budgets %))
        known    (:value remote)]
    (when (or (nil? known) (seq (pressing known)))
      (page/panel {:title "Orçamentos sob pressão"}
                  (page/loaded remote
                               #(figures/bars action
                                              (map figures/budget-bar
                                                   (pressing %))))))))

(defn- summarized
  [{:keys [expense previous-month until]}]
  (let [difference (:difference-cents expense)
        amount     (cents/display (abs difference))
        month      (calendar/display-month previous-month)]
    (str (cond
           (pos? difference)
           (str "Você gastou " amount " a mais que em " month ".")

           (neg? difference)
           (str "Você gastou " amount " a menos que em " month ".")

           :else
           (str "Você gastou o mesmo que em " month "."))
         (when until
           (str " Os dois meses contam só até o dia "
                (calendar/day-of-month until)
                ".")))))

(defn- difference
  [{:keys [difference-cents]}]
  (names/amount {:direction    (if (pos? difference-cents) :income :expense)
                 :amount-cents (abs difference-cents)}))

(defn- change-table
  [categories changes]
  (table/stacked :category
                 [(table/text (field/label-of :category)
                              #(names/category categories (:category %)))
                  (table/number "Mês anterior"
                                #(cents/display (:previous-cents %)))
                  (table/number "Este mês"
                                #(cents/display (:total-cents %)))
                  (table/number "Diferença" difference)]
                 (take highlighted-changes changes)))

(defn changes
  "Draws what is different from the month before. Silent when there is nothing
   to compare.
   - categories: the categories
   - remote: the changes, in their situation"
  [categories remote]
  (let [known      (:value remote)
        expense    (:expense known)
        something? (and expense
                        (pos? (:total-cents expense))
                        (pos? (:previous-cents expense)))]
    (when (or (nil? known) something?)
      (page/panel {:title "O que mudou"}
                  (page/loaded remote
                               (fn [found]
                                 (list
                                  [:p (summarized found)]
                                  (when (seq (:categories found))
                                    (change-table categories
                                                  (:categories found))))))))))

(defn- statement-payment
  [{:keys [due-on remaining-cents overdue]
    :as   statement}]
  {:date         due-on
   :amount-cents remaining-cents
   :card         (:name statement)
   :overdue?     overdue})

(defn- payments-of
  [{:keys [expenses statements]}]
  (sort-by :date (concat (map statement-payment statements) expenses)))

(defn- subject
  [state {:keys [card overdue? description account recorded]}]
  (if card
    (list (route/link :accounts {} (str "Fatura · " card))
          (when overdue?
            [:span.table-detail.overdue "Vencida"]))
    (list description
          (names/account-detail state account)
          (when-not recorded
            (page/detail "Recorrente ainda não lançado")))))

(defn- payment-table
  "Two payments can be equal: only the place tells them apart."
  [state payments]
  (table/scrolling :place
                   [(table/date (field/label-of :date)
                                (comp calendar/display-day :date))
                    (table/words (field/label-of :description)
                                 #(subject state %))
                    (table/number (field/label-of :amount-cents)
                                  (comp cents/display :amount-cents))]
                   (map-indexed #(assoc %2 :place %1) payments)))

(defn upcoming
  "Draws what has to be paid in the next days. Silent when there is nothing.
   - state: the state
   - remote: the payments, in their situation"
  [state remote]
  (let [known (:value remote)]
    (when (or (nil? known) (seq (payments-of known)))
      (page/panel {:title "Contas a vencer"}
                  (page/loaded remote
                               (fn [found]
                                 (list
                                  [:p.explanation
                                   (str "De hoje até daqui a "
                                        (:days found)
                                        " dias.")]
                                  (payment-table state
                                                 (payments-of found)))))))))
