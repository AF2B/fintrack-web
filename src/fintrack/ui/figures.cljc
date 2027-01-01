(ns fintrack.ui.figures
  "Numbers in sight: a row of the important ones, and horizontal bars."
  (:require
   [fintrack.ui.names :as names]
   [fintrack.ui.words :as words]
   [fintrack.value.cents :as cents]
   [fintrack.value.share :as share]))

(defn row
  "Draws a row of numbers. The first one is the one that matters the most.
   - label: what they are about
   - figures: the name of each one and its value"
  [label & figures]
  (into [:dl.figures {:aria-label label}]
        (map (fn [[title value]]
               [:div.figure
                [:dt title]
                [:dd value]]))
        figures))

(defn- bar
  [action {:keys [id label value share-bp over?]}]
  [:li
   {:replicant/key id}
   (if action
     [:button.bars-choice
      {:type "button"
       :on   {:click (conj action id)}}
      label]
     [:span label])
   [:span.bars-value value]
   ;; The text says everything, so the bar itself is decoration.
   [:span.bars-track {:aria-hidden "true"}
    [:span
     {:class (if over? "bars-over" "bars-bar")
      :style {:inline-size (str (share/percent share-bp) "%")}}]]])

(defn bars
  "Draws shares of a whole.
   - action: what opens the thing behind a bar, which receives its identifier,
     or nil when nothing does
   - items: each bar, a map of its `:id`, its `:label`, its `:value`, its
     `:share-bp` and whether it is `:over?` the limit"
  [action items]
  (into [:ul.bars] (map #(bar action %)) items))

(defn budget-bar
  "Returns the bar of a budget.
   - budget: the budget"
  [budget]
  (let [{:keys [category spent-cents limit-cents used-bp status]} budget]
    {:id       (:id category)
     :label    (words/listed (str (:icon category) " " (:label category))
                             (names/budget-status->name status))
     :value    (words/listed (str (cents/display spent-cents)
                                  " de "
                                  (cents/display limit-cents))
                             (share/display used-bp))
     :share-bp used-bp
     :over?    (= :over status)}))

(defn spending-bars
  "Returns the bars of where the money went.
   - categories: the categories
   - spending: what went to each one"
  [categories spending]
  (map (fn [{:keys [category total-cents share-bp]}]
         {:id       category
          :label    (names/category categories category)
          :value    (words/listed (cents/display total-cents)
                                  (share/display share-bp))
          :share-bp share-bp})
       spending))
