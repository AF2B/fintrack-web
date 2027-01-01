(ns fintrack.state.months
  "The month that the pages show. It stays the same from one page to another."
  (:require
   [fintrack.state.query :as query]))

(defn- select
  [chosen {:keys [current months]}]
  {:month   (or (some #{chosen} months) current)
   :current current
   :months  months})

(defn shown
  "Returns, in its situation, a map of the `:month` on the screen, of the
   `:current` one, and of all the `:months`. A month that is gone gives its
   place to the current one.
   - state: the state"
  [state]
  (let [remote (query/remote state [:months])]
    (cond-> remote
      (= :loaded (:phase remote)) (update :value
                                          #(select (:chosen-month state) %)))))

(defn known
  "Returns the same as `shown`, or nil while it is not here.
   - state: the state"
  [state]
  (:value (shown state)))

(defn choose
  "Shows another month.
   - state: the state
   - month: the month"
  [state month]
  (assoc state :chosen-month month))

(defn follow
  "Tells a page that its month changed: what the person was doing with one does
   not go with them to another.
   - state: the state
   - changed: a function of the state"
  [state changed]
  (let [{:keys [month]} (known state)
        before          (get-in state [:page :month])]
    (cond-> state
      (and month before (not= before month)) changed
      month                                  (assoc-in [:page :month] month))))

(def handlers
  "What this part of the state does for each action."
  {:months/choose choose})
