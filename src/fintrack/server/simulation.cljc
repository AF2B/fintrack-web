(ns fintrack.server.simulation
  "What would happen to the balance if a person decided something. A change is a
   map with one of the `kinds`:

   - `:purchase`, something new, at once or in installments;
   - `:monthly`, money that would come in or go out every month;
   - `:recurring`, another amount for what repeats, where zero ends it;
   - `:settlement`, paying today what is left of a plan."
  (:require
   [fintrack.codec :as codec]
   [fintrack.http :as http]
   [fintrack.server.entries :as entries]
   [fintrack.server.months :as months]))

(def ^:private kind->list
  "The services read one list for each kind."
  {:purchase   :purchases
   :monthly    :monthly
   :recurring  :recurring
   :settlement :settlements})

(def kinds
  "Every kind of change."
  (set (keys kind->list)))

(def ^:private scenario
  (codec/object
   {:months       codec/whole
    :living-cents (codec/optional codec/whole)
    :purchases    (codec/many
                   (codec/object {:amount-cents codec/whole
                                  :installments codec/whole
                                  :date         codec/day
                                  :account      (codec/optional codec/text)}))
    :monthly      (codec/many
                   (codec/object {:direction    entries/direction
                                  :amount-cents codec/whole
                                  :from         codec/month
                                  :until        (codec/optional codec/month)}))
    :recurring    (codec/many
                   (codec/object {:id           codec/text
                                  :amount-cents codec/whole
                                  :from         codec/month}))
    :settlements  (codec/many
                   (codec/object {:plan-id      codec/text
                                  :amount-cents codec/whole}))}))

(def ^:private outlook
  (codec/object {:months         (codec/many months/forecast-month)
                 :average-cents  codec/whole
                 :lowest-cents   codec/whole
                 :negative-month (codec/optional codec/month)}))

(def simulation
  "The next months as they are and as they would be, and the statements of the
   cards that the changes make larger."
  (codec/object {:living-cents codec/whole
                 :current      outlook
                 :changed      outlook
                 :cards        (codec/many
                                (codec/object {:account       codec/text
                                               :name          codec/text
                                               :due-on        codec/day
                                               :current-cents codec/whole
                                               :changed-cents codec/whole}))}))

(defn- lists-of
  [changes]
  (let [kind->changes (group-by :kind changes)]
    (into {}
          (map (fn [[kind property]]
                 [property (get kind->changes kind [])]))
          kind->list)))

(defn simulating
  "Asks what would happen.
   - decided: a map of `:months`, how many to look at, `:living-cents`, the
     day-to-day spending of a month or nil for the average, and `:changes`"
  [decided]
  (let [{:keys [months living-cents changes]} decided]
    (-> (http/reading "/months/simulation" simulation)
        (assoc :method :post)
        (http/with-body scenario
          (assoc (lists-of changes)
                 :months months
                 :living-cents living-cents)))))

(defn change-fields
  "Returns the name that the services give to each change when they refuse it,
   such as `purchases[1]`.
   - changes: the changes, in order"
  [changes]
  (first
   (reduce (fn [[fields kind->count] {:keys [kind]}]
             (let [position (get kind->count kind 0)]
               [(conj fields
                      (str (name (kind->list kind)) "[" position "]"))
                (assoc kind->count kind (inc position))]))
           [[] {}]
           changes)))
