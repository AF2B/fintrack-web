(ns fintrack.ui.chart
  "A line of an amount over time, with the same numbers in a table. A line is a
   map of its `:label`, what the amount is; of the `:moment`, the title of the
   column with the moments; of its `:points`, in order, each one with its
   `:position`, its `:amount-cents` and its `:label`; and of how it was
   `:before`, drawn behind, with a `:label` and its `:amounts`."
  (:require
   [clojure.string :as str]
   [fintrack.ui.table :as table]
   [fintrack.value.cents :as cents]))

(def ^:private full 100.0)

(def ^:private label-room
  "The height of a label of the scale, in percent of the chart."
  9.0)

(defn- percent-of
  "How far a value is from the start of a range; the middle when the range is a
   single value."
  [start
   end
   value]
  (if (= start end)
    (/ full 2)
    (* full (/ (double (- value start)) (- end start)))))

(defn nearest
  "Returns the place of the closest value, or nil when there is none.
   - target: the value to look for
   - positions: the values"
  [target positions]
  (when (seq positions)
    (first (apply min-key
                  (fn [[_ value]]
                    (abs (- value target)))
                  ;; The first of two that are as close wins.
                  (reverse (map-indexed vector positions))))))

(defn- every-amount
  [{:keys [points before]}]
  (into (mapv :amount-cents points) (:amounts before)))

(defn- range-of
  "Zero is always in sight, so that the height of the line never misleads."
  [line]
  (let [amounts (conj (every-amount line) 0)]
    {:highest (apply max amounts)
     :lowest  (apply min amounts)}))

(defn- top-of
  [{:keys [highest lowest]} amount]
  (percent-of highest lowest amount))

(defn- scale
  "The amounts beside the chart. Zero is one of them when its label has room."
  [{:keys [highest lowest]
    :as   limits}]
  (let [zero  (top-of limits 0)
        room? (<= label-room zero (- full label-room))]
    (distinct (if room? [highest 0 lowest] [highest lowest]))))

(defn- lefts
  [points]
  (let [start (:position (first points) 0)
        end   (:position (peek points) 0)]
    (mapv #(percent-of start end (:position %)) points)))

(defn- placed-points
  [{:keys [points before]
    :as   line}]
  (let [limits (range-of line)]
    (mapv (fn [point left earlier]
            (assoc point
                   :left left
                   :top (top-of limits (:amount-cents point))
                   :before earlier))
          points
          (lefts points)
          (concat (:amounts before) (repeat nil)))))

(defn- percent
  [value]
  (str value "%"))

(defn- corners
  [placed top]
  (str/join " " (map #(str (:left %) "," (top %)) placed)))

(defn- picture
  [{:keys [label before]
    :as   line}
   placed]
  (let [limits (range-of line)
        zero   (str (top-of limits 0))]
    [:svg.line-chart-svg
     {:role                "img"
      :aria-label          label
      :viewBox             "0 0 100 100"
      :preserveAspectRatio "none"}
     [:line.line-chart-zero
      {:x1 "0"
       :x2 "100"
       :y1 zero
       :y2 zero}]
     (when before
       [:polyline.line-chart-before
        {:points (corners placed #(top-of limits (or (:before %) 0)))}])
     [:polyline.line-chart-line {:points (corners placed :top)}]]))

(defn- dot
  [{:keys [left top]}]
  [:span.line-chart-dot
   {:style {:left (percent left)
            :top  (percent top)}}])

(defn- tip
  "The numbers of the moment under the pointer."
  [{:keys [before]} {:keys [left amount-cents label]
                     :as   placed}]
  (list
   [:span.line-chart-cursor {:style {:left (percent left)}}]
   (dot placed)
   [:span
    {:class (if (< (/ full 2) left)
              "line-chart-tip-left"
              "line-chart-tip-right")
     :style {:left (percent left)}}
    [:strong (cents/display amount-cents)]
    (when-let [earlier (:before placed)]
      [:span (str (:label before) " " (cents/display earlier))])
    label]))

(defn- ends
  [points]
  (if (< 1 (count points))
    [(first points) (peek points)]
    points))

(defn- plot
  [state
   id
   line]
  (let [placed (placed-points line)
        limits (range-of line)
        active (get placed (get-in state [:page :charts id] -1))
        point  [:chart/point id (mapv :left placed) :event/percent]]
    [:div.line-chart-chart
     (into [:div.line-chart-scale {:aria-hidden "true"}]
           (map (fn [amount]
                  [:span
                   {:style {:top (percent (top-of limits amount))}}
                   (cents/display amount)]))
           (scale limits))
     [:div.line-chart-plot
      {:on {:pointermove  point
            :pointerdown  point
            :pointerleave [:chart/leave id]}}
      (picture line placed)
      (when (= 1 (count placed))
        (dot (first placed)))
      (when active
        (tip line active))]
     (into [:div.line-chart-moments {:aria-hidden "true"}]
           (map (fn [{:keys [label]}]
                  [:span label]))
           (ends (:points line)))]))

(defn- as-table
  [{:keys [label moment before]
    :as   line}]
  (table/scrolling (comp str :position)
                   [(table/text moment :label)
                    (when before
                      (table/number (:label before)
                                    #(cents/display (or (:before %) 0))))
                    (table/number label #(cents/display (:amount-cents %)))]
                   (placed-points line)))

(defn view
  "Draws a line.
   - state: the state
   - id: tells the chart from the others of its page
   - line: the line"
  [state
   id
   line]
  (let [{:keys [label before]} line]
    [:figure.line-chart
     (when before
       [:figcaption.line-chart-legend
        [:span.line-chart-key-before (:label before)]
        [:span.line-chart-key label]])
     (plot state id line)
     [:details.line-chart-details
      [:summary "Ver em tabela"]
      (as-table line)]]))

(def handlers
  "What the charts do for each action."
  {:chart/point (fn [state id positions place]
                  (assoc-in state
                            [:page :charts id]
                            (nearest place positions)))
   :chart/leave (fn [state id]
                  (update-in state [:page :charts] dissoc id))})
