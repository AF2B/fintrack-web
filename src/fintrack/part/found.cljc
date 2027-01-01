(ns fintrack.part.found
  "Entries of any month, with what they add up to."
  (:require
   [fintrack.ui.button :as button]
   [fintrack.ui.field :as field]
   [fintrack.ui.figures :as figures]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]))

(defn many
  "Says how many entries there are.
   - howmany: how many"
  [howmany]
  (str howmany (if (= 1 howmany) " lançamento" " lançamentos")))

(defn- described
  [{:keys [description note]}]
  (list description
        (when (not= "" note)
          (page/detail note))))

(defn- opening
  [action {:keys [description date]}]
  (button/view {:kind   :quiet
                :label  "Abrir mês"
                :named  (str "Abrir o mês de "
                             description
                             ", "
                             (calendar/display-day date))
                :action (conj action date)}))

(defn view
  "Draws the entries.
   - options: the `:label` of what they add up to, the `:categories`, and the
     action that shows the month of an entry, `:open`, which receives its day,
     or nil when there is none
   - entries: what was found"
  [options entries]
  (let [{:keys [label categories open]}      options
        {:keys [transactions summary]}       entries
        total                                (:count entries)
        listed                               (count transactions)]
    (list
     (figures/row label
                  ["Entradas" (cents/display (:income-cents summary))]
                  ["Saídas" (cents/display (:expense-cents summary))])
     (table/tall :id
                 [(table/date (field/label-of :date)
                              (comp calendar/display-day :date))
                  (table/words (field/label-of :description) described)
                  (table/text (field/label-of :category)
                              #(names/category categories (:category %)))
                  (table/number (field/label-of :amount-cents) names/amount)
                  (when open
                    (table/actions #(opening open %)))]
                 transactions)
     [:p.count
      (if (= listed total)
        (many total)
        (str "Os " listed " mais recentes de " total))])))
