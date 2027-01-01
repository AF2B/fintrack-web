(ns fintrack.state.shopping
  "The shopping list of a person. It lives only in this browser, so that it is
   there when the person gets to the store. Two people may use the same browser:
   each one has a list."
  (:require
   [fintrack.codec :as codec]
   [fintrack.server.prices :as prices]
   [fintrack.state.effect :as effect]))

(def ^:private usual-trip-cost-cents
  "Without a cost, a second store would be worth it for a single cent."
  1000)

(def ^:private most-items
  "The services compare this many at once."
  100)

(def ^:private empty-list
  {:items           []
   :trip-cost-cents usual-trip-cost-cents})

(defn shopping-list
  "Returns the list: its `:items`, and the `:trip-cost-cents`, what going to
   each store costs.
   - state: the state"
  [state]
  (get-in state [:shopping :list] empty-list))

(defn owner
  "Returns whose list it is, or nil while nobody is known.
   - state: the state"
  [state]
  (get-in state [:shopping :person]))

(defn full?
  "Whether no other item fits.
   - known: the list"
  [known]
  (<= most-items (count (:items known))))

(defn- same?
  [one other]
  (= (select-keys one [:description :unit])
     (select-keys other [:description :unit])))

(defn with-item
  "Returns the list with an item. The same product again only changes how much.
   - known: the list
   - item: its `:description`, its `:unit` and its `:quantity-e4`"
  [known item]
  (update known
          :items
          (fn [items]
            (if (some #(same? item %) items)
              (mapv #(if (same? item %) item %) items)
              (conj items item)))))

(defn without-item
  "Returns the list without an item.
   - known: the list
   - item: the item"
  [known item]
  (update known :items (partial filterv #(not (same? item %)))))

(defn- place
  [person]
  (str "fintrack.shopping." person))

(defn- open
  "Brings the list of a person, unless it is already here."
  [state person]
  (if (= person (owner state))
    state
    (let [found (codec/decode prices/shopping-list
                              (effect/kept state (place person)))]
      (assoc state
             :shopping {:person person
                        :list   (if (codec/invalid? found)
                                  empty-list
                                  found)}))))

(defn change
  "Changes the list and keeps it. A browser that keeps nothing still shows it.
   - state: the state
   - how: a function of the list
   - arguments: what else the function needs"
  [state
   how
   &
   arguments]
  (let [changed (apply how (shopping-list state) arguments)
        person  (owner state)]
    (cond-> (assoc-in state [:shopping :list] changed)
      person (effect/save (place person)
                          (codec/encode prices/shopping-list changed)
                          nil))))

(def handlers
  "What this part of the state does for each action."
  {:shopping/open        open
   :shopping/remove-item #(change %1 without-item %2)
   :shopping/clear       #(change % assoc :items [])})
