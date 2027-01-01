(ns fintrack.state.outbox
  "Entries written without a network. They wait in this browser, each one with
   the key that makes the services record it once, until they can be sent. The
   `:outbox` of the state is a map of `:person`, the e-mail of whose entries
   these are, the `:waiting` ones, a map of `:refused` keys and why the services
   did not take them, and whether it is `:sending?`."
  (:require
   [fintrack.codec :as codec]
   [fintrack.failure :as failure]
   [fintrack.http :as http]
   [fintrack.server.entries :as entries]
   [fintrack.server.session :as session]
   [fintrack.state.effect :as effect]
   [fintrack.state.query :as query]))

(def ^:private between-attempts-ms 30000)

(def ^:private waiting-codec
  (codec/many (codec/object {:key   codec/text
                             :entry entries/entry})))

(defn- place-of
  [person]
  (str "fintrack.outbox." person))

(defn- kept-entries
  [state person]
  (let [waiting (codec/decode waiting-codec
                              (effect/kept state (place-of person)))]
    (if (codec/invalid? waiting)
      []
      waiting)))

(defn- change
  "Another tab may have changed what waits: the browser has the last word."
  [state
   entry-key
   how
   done]
  (let [person (get-in state [:outbox :person])]
    (if person
      (let [waiting (how (kept-entries state person))]
        (effect/save state
                     (place-of person)
                     (codec/encode waiting-codec waiting)
                     [:outbox/saved {:key     entry-key
                                     :waiting waiting
                                     :done    done}]))
      (cond-> state
        done (effect/dispatch (conj done false))))))

(defn- saved
  [state
   {:keys [waiting done]
    :as   kept}
   accepted?]
  (cond-> state
    accepted? (assoc-in [:outbox :waiting] waiting)
    accepted? (update-in [:outbox :refused] dissoc (:key kept))
    done      (effect/dispatch (conj done accepted?))))

(defn- with-entry
  [waiting one]
  (let [same? #(= (:key one) (:key %))]
    (if (some same? waiting)
      (mapv #(if (same? %) one %) waiting)
      (conj waiting one))))

(defn add
  "Keeps an entry, in the place of the one with the same key.
   - state: the state
   - one: a map of its `:key` and of the `:entry`
   - done: the action that is told whether the browser accepted it: otherwise
     the entry would be lost"
  [state
   one
   done]
  (change state (:key one) #(with-entry % one) done))

(defn discard
  "Takes an entry out: the services have it, or the person gave up on it.
   - state: the state
   - entry-key: its key
   - done: the action that is told whether the browser accepted it, or nil"
  [state
   entry-key
   done]
  (change state
          entry-key
          (partial filterv #(not= entry-key (:key %)))
          done))

(defn creating
  "Describes the request that records an entry. The key makes it safe to send
   again what may have arrived.
   - one: a map of its `:key` and of the `:entry`"
  [one]
  (assoc (entries/creating (:key one) (:entry one))
         :patience-ms http/patience-ms))

(defn- ready
  "The refused ones wait for the person."
  [{:keys [waiting refused]}]
  (remove #(contains? refused (:key %)) waiting))

(defn send-waiting
  "Tries to send what waits, and to read again what could not be read.
   - state: the state"
  [state]
  (let [{:keys [outbox offline?]} state]
    (if (or (:sending? outbox)
            (and (empty? (ready outbox)) (not offline?)))
      state
      (-> state
          (assoc-in [:outbox :sending?] true)
          (effect/send-request (assoc session/reading
                                      :patience-ms http/patience-ms)
                               [:outbox/person-known (vec (ready outbox))])))))

(defn- send-all
  "Sends the refused entries too: what refused them may be gone."
  [state]
  (send-waiting (assoc-in state [:outbox :refused] {})))

(defn- send-next
  [state waiting]
  (if-let [one (first waiting)]
    (effect/send-request state
                         (creating one)
                         [:outbox/sent one (subvec waiting 1)])
    (query/refresh state [:outbox/delivered])))

(defn- person-known
  [state
   waiting
   {:keys [value failure]}]
  (cond
    failure
    (assoc-in state [:outbox :sending?] false)

    (= (:email value) (get-in state [:outbox :person]))
    (send-next state waiting)

    ;; Somebody else signed in meanwhile: the entries are not theirs.
    :else
    (send-next state [])))

(defn- sent
  [state
   one
   others
   {:keys [failure]}]
  (cond
    (nil? failure)
    (send-next (discard state (:key one) nil) others)

    (failure/about-request? failure)
    (send-next (assoc-in state [:outbox :refused (:key one)] failure) others)

    :else
    (send-next state [])))

(defn- delivered
  [state]
  (assoc-in state [:outbox :sending?] false))

(defn welcome
  "Brings what a person left waiting, the first time that the site knows who it
   is. Two people may use the same browser.
   - state: the state
   - person: the e-mail"
  [state person]
  (if (= person (get-in state [:outbox :person]))
    state
    (send-waiting (assoc state
                         :outbox {:person   person
                                  :waiting  (kept-entries state person)
                                  :refused  {}
                                  :sending? false}))))

(defn keep-sending
  "Tries from time to time, while there is a reason to. It never ends.
   - state: the state"
  [state]
  (effect/add state [:timer/start {:after-ms between-attempts-ms
                                   :action   [:outbox/tick]}]))

(def handlers
  "What this part of the state does for each action."
  {:outbox/saved        saved
   :outbox/send         send-waiting
   :outbox/send-all     send-all
   :outbox/person-known person-known
   :outbox/sent         sent
   :outbox/delivered    delivered
   :outbox/tick         (comp keep-sending send-waiting)})
