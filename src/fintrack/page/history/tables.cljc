(ns fintrack.page.history.tables
  "The tables that compare the months, the years and the files of the history."
  (:require
   [fintrack.server.history :as history]
   [fintrack.ui.button :as button]
   [fintrack.ui.field :as field]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]
   [fintrack.value.share :as share]))

(defn- money
  [title & path]
  (table/number title #(cents/display (get-in % path))))

(def ^:private totals
  [(money "Entradas" :summary :income-cents)
   (money "Saídas" :summary :expense-cents)
   (money "Saldo" :summary :balance-cents)])

(defn- spending-rate
  "Without money coming in, there is nothing to compare the spending with."
  [{:keys [summary]}]
  (let [{:keys [income-cents spending-rate-bp]} summary]
    (if (zero? income-cents)
      words/nothing
      (share/display spending-rate-bp))))

(defn months
  "Draws one line for each month.
   - lines: the months"
  [lines]
  (table/stacked :month
                 (concat [(table/text words/month
                                      (comp calendar/display-month :month))]
                         totals
                         [(table/number "Taxa de gasto" spending-rate)])
                 lines))

(defn years
  "Draws one line for each year.
   - lines: the years"
  [lines]
  (table/stacked :year
                 (concat [(table/heading "Ano" (comp str :year))
                          (table/number "Meses" (comp str :month-count))]
                         totals
                         [(money "Entradas por mês" :monthly-income-cents)
                          (money "Saídas por mês" :monthly-expense-cents)])
                 lines))

(defn- removing
  [{:keys [id]
    :as   archive}]
  {:kind    :question
   :title   "Remover arquivo"
   :text    (str "Remover “"
                 (:name archive)
                 "” e os seus lançamentos? Não dá para desfazer.")
   :confirm "Remover"
   :request (history/removing id)})

(defn- buttons
  "A closed month leaves the history when it is opened again, and not from
   here."
  [{:keys [origin]
    :as   archive}]
  ;; No default: an unknown origin is a defect and must fail.
  (case origin
    :closed-month  nil
    :imported-file (button/quiet "Remover"
                                 (:name archive)
                                 [:window/open (removing archive)])))

(defn archives
  "Draws the closed months and the imported files.
   - lines: the periods"
  [lines]
  (table/stacked
   :id
   (concat [(table/words "Período"
                         (fn [{:keys [month origin]
                               :as   archive}]
                           (list (if month
                                   (calendar/display-month month)
                                   (:name archive))
                                 (page/detail (names/origin->name origin)))))
            (table/date "Registrado em"
                        (comp calendar/display-day :registered-on))
            (table/number "Lançamentos" (comp str :count))]
           totals
           [(table/actions buttons)])
   lines))

(defn- month-column
  [{:keys [month spending]}]
  (let [category->total (into {}
                              (map (juxt :category :total-cents))
                              spending)]
    (table/number (calendar/display-short-month month)
                  (fn [{:keys [category]}]
                    (if-let [total (category->total category)]
                      (cents/display total)
                      words/nothing)))))

(defn spending-by-month
  "Draws one line for each category, and one column for each month.
   - categories: the categories
   - known: the history"
  [categories known]
  (table/scrolling :category
                   (cons (table/heading (field/label-of :category)
                                        #(names/category categories
                                                         (:category %)))
                         (map month-column (:months known)))
                   (:spending known)))
