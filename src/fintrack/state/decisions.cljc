(ns fintrack.state.decisions
  "Decisions that a person is trying out: a map of how many `:months` to look
   at, of the `:living-cents`, the day-to-day spending of a month or nil for the
   average, and of the ones already `:made`, each one with its `:number`, its
   `:label` and its `:change`. They live only on the screen: nothing here is
   recorded."
  (:require
   [fintrack.server.simulation :as simulation]
   [fintrack.value.calendar :as calendar]))

(def months-choices
  "For how many months a person can look ahead."
  [6 12 24])

(def ^:private most-of-kind
  "The services take this many changes of each kind."
  20)

(def start
  "Before a person decides anything."
  {:months       12
   :living-cents nil
   :made         []})

(defn- same-settlement?
  [one other]
  (and (= :settlement (:kind one) (:kind other))
       (= (:plan-id one) (:plan-id other))))

(defn with-change
  "Adds a decision. A plan is paid off only once, so the last amount wins.
   - decisions: the decisions
   - label: how the person calls it
   - change: what it changes"
  [decisions
   label
   change]
  (update decisions
          :made
          (fn [made]
            (conj (filterv #(not (same-settlement? change (:change %))) made)
                  {:number (inc (reduce max 0 (map :number made)))
                   :label  label
                   :change change}))))

(defn without-change
  "Takes a decision back.
   - decisions: the decisions
   - number: the number of the decision"
  [decisions number]
  (update decisions :made (partial filterv #(not= number (:number %)))))

(defn full?
  "Whether no other decision of a kind fits.
   - decisions: the decisions
   - kind: the kind of change"
  [decisions kind]
  (<= most-of-kind
      (count (filter #(= kind (get-in % [:change :kind]))
                     (:made decisions)))))

(defn- from-today
  "A purchase of a day that has passed would happen today."
  [today change]
  (cond-> change
    (= :purchase (:kind change)) (update :date #(calendar/latest today %))))

(defn scenario
  "Returns what the services simulate.
   - decisions: the decisions
   - today: the day of today"
  [decisions today]
  (let [{:keys [months living-cents made]} decisions]
    {:months       months
     :living-cents living-cents
     :changes      (mapv #(from-today today (:change %)) made)}))

(defn- start-of
  [today {:keys [kind date from]}]
  ;; No default: an unknown kind is a defect and must fail.
  (case kind
    :purchase   (calendar/month-of date)
    :monthly    from
    :recurring  from
    :settlement (calendar/month-of today)))

(defn listed
  "Returns the decisions as a person sees them. Each one may have a `:problem`:
   `:refused-now`, when the services do not accept it anymore, or `:too-late`,
   when it starts after the period.
   - decisions: the decisions
   - today: the day of today
   - refused: the fields that the services refused"
  [decisions
   today
   refused]
  (let [{:keys [months made]} decisions
        last-month            (calendar/add-months (dec months)
                                                   (calendar/month-of today))]
    (mapv (fn [{:keys [change]
                :as   decision}
               field]
            (assoc decision
                   :change (from-today today change)
                   :problem (cond
                              (contains? refused field)
                              :refused-now

                              (calendar/before? last-month
                                                (start-of today change))
                              :too-late)))
          made
          (simulation/change-fields (map :change made)))))
