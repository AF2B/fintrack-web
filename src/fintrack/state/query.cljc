(ns fintrack.state.query
  "What the services have, shared by every part of the screen that shows it.

   A query is a vector of its kind and, when there are several values of it, of
   what tells one from another: `[:sheet {:month :filter}]`. The screen says
   which ones it needs, as a function of the state. A value is read once however
   many parts need it, read again after a change, and its request is cancelled
   when nobody needs it anymore.

   Each value is a map with a `:phase` of `phases`. A `:loaded` one has its
   `:value`, and a `:failure` too when reading it again did not work."
  (:require
   [clojure.set :as set]
   [fintrack.codec :as codec]
   [fintrack.failure :as failure]
   [fintrack.http :as http]
   [fintrack.server.accounts :as accounts]
   [fintrack.server.allowance :as allowance]
   [fintrack.server.attachments :as attachments]
   [fintrack.server.budgets :as budgets]
   [fintrack.server.categories :as categories]
   [fintrack.server.entries :as entries]
   [fintrack.server.goals :as goals]
   [fintrack.server.history :as history]
   [fintrack.server.journal :as journal]
   [fintrack.server.months :as months]
   [fintrack.server.plans :as plans]
   [fintrack.server.prices :as prices]
   [fintrack.server.recurring :as recurring]
   [fintrack.server.session :as session]
   [fintrack.server.simulation :as simulation]
   [fintrack.state.effect :as effect]))

(def phases
  "Every situation of a value."
  #{:loading :failed :loaded})

(def loading
  "A value that is on its way."
  {:phase :loading})

(def ^:private fresh-for-ms
  "How long a value is good enough to be shown without reading it again."
  30000)

(def ^:private first-wait-ms 1000)

(def ^:private last-wait-ms 2000)

(def ^:private kind->kept
  "What the browser keeps, so that an entry can be written without a network."
  {:session    {:place "fintrack.memory.session"
                :codec session/session}
   :accounts   {:place "fintrack.memory.accounts"
                :codec accounts/accounts}
   :categories {:place "fintrack.memory.categories"
                :codec categories/categories}
   :months     {:place "fintrack.memory.months"
                :codec months/months}})

(defn- request-of
  [[kind argument]]
  ;; No default: an unknown kind is a defect and must fail.
  (case kind
    :accounts           accounts/reading
    :allowance          (allowance/reading argument)
    :budgets            (budgets/reading argument)
    :categories         categories/reading
    :changes            (months/reading-changes argument)
    :comparison         (journal/comparing argument)
    :contributions      (goals/reading-contributions argument)
    :coupon             (attachments/reading-coupon argument)
    :forecast           months/reading-forecast
    :found              (entries/searching argument)
    :goals              goals/reading
    :history            history/reading
    :inflation          (prices/comparing argument)
    :journal            (journal/reading argument)
    :months             months/reading
    :official-inflation prices/reading-official
    :plans              plans/reading
    :prices             prices/reading
    :recurring          recurring/reading
    :recurring-summary  recurring/reading-summary
    :session            session/reading
    :sheet              (entries/reading-sheet (:month argument)
                                               (:filter argument))
    :shopping           (prices/planning argument)
    :simulation         (simulation/simulating argument)
    :statement-entries  (entries/reading-statement (:card argument)
                                                   (:closes-on argument))
    :statements         (accounts/reading-statements argument)
    :transfers          accounts/reading-transfers
    :upcoming           months/reading-upcoming
    :usual              (budgets/reading-usual argument)))

;; What a screen reads.

(defn remote
  "Returns a value in its situation.
   - state: the state
   - query: the query"
  [state query]
  (get-in state [:queries query] loading))

(defn loaded
  "Returns a value, or nil while it is not here.
   - state: the state
   - query: the query"
  [state query]
  (:value (remote state query)))

(defn together
  "Returns several values in the situation of all of them: there is something
   to show once every one is here. Its value is a map with the same keys.
   - key->remote: each value in its situation, by a key"
  [key->remote]
  (let [remotes (vals key->remote)
        failed  (first (filter #(= :failed (:phase %)) remotes))]
    (cond
      failed
      failed

      (some #(= :loading (:phase %)) remotes)
      loading

      :else
      {:phase :loaded
       :value (update-vals key->remote :value)})))

(defn all
  "Returns several values of the services together: see `together`.
   - state: the state
   - key->query: each query, by a key"
  [state key->query]
  (together (update-vals key->query #(remote state %))))

(defn stale-failure
  "Returns why a value on the screen may be old, or nil when none is.
   - state: the state"
  [state]
  (some (fn [query]
          (let [{:keys [phase failure]} (remote state query)]
            (when (= :loaded phase)
              failure)))
        (:watched state)))

;; What does not blink while a person types.

(defn keep-last
  "Keeps a value of the page, for `remote-or-last`.
   - state: the state
   - place: names the value in the page
   - subject: what the value is about
   - query: the query"
  [state
   place
   subject
   query]
  (let [value (loaded state query)]
    (cond-> state
      value (assoc-in [:page :last place] {:subject subject
                                           :value   value}))))

(defn remote-or-last
  "Returns a value in its situation. While it is on its way, it is the last one
   that was about the same subject.
   - state: the state
   - place: names the value in the page
   - subject: what the value is about
   - query: the query"
  [state
   place
   subject
   query]
  (let [found  (remote state query)
        before (get-in state [:page :last place])]
    (if (and (= :loading (:phase found))
             before
             (= subject (:subject before)))
      {:phase :loaded
       :value (:value before)}
      found)))

;; How it is read.

(defn- place-of
  [kind]
  (:place (kind->kept kind)))

(defn- reading?
  [state query]
  (some? (get-in state [:queries query :token])))

(defn- old?
  [state query]
  (let [read-at (get-in state [:queries query :read-at])]
    (or (nil? read-at)
        (< fresh-for-ms (- (get-in state [:world :now]) read-at)))))

(defn- cancel
  [state query]
  (if-let [token (get-in state [:queries query :token])]
    (-> state
        (update-in [:queries query] dissoc :token :wait-ms)
        (effect/add [:http/cancel token]))
    state))

(defn- send-query
  [state query]
  (let [request  (cond-> (request-of query)
                   (kind->kept (first query))
                   (assoc :patience-ms http/patience-ms))
        reading  (effect/send-request state request [:query/answered query])
        token    (:last-token reading)]
    (assoc-in reading [:queries query :token] token)))

(defn- start
  [state query]
  (let [value? (= :loaded (:phase (remote state query)))]
    (cond-> (cancel state query)
      (not value?) (assoc-in [:queries query] loading)
      true         (assoc-in [:queries query :wait-ms] first-wait-ms)
      true         (send-query query))))

(defn- finish-refreshes
  [state query]
  (let [refreshes (map #(update % :waiting disj query) (:refreshes state))
        done?     (comp empty? :waiting)]
    (reduce effect/dispatch
            (assoc state :refreshes (filterv (complement done?) refreshes))
            (keep :action (filter done? refreshes)))))

(defn- settle
  [state
   query
   {:keys [value failure]}]
  (let [loaded?  (= :loaded (:phase (remote state query)))
        settled  (update-in state [:queries query] dissoc :token :wait-ms)
        recorded (cond
                   (nil? failure)
                   (assoc-in settled
                             [:queries query]
                             {:phase   :loaded
                              :value   value
                              :read-at (get-in state [:world :now])})

                   loaded?
                   (update-in settled
                              [:queries query]
                              #(assoc (dissoc % :read-at) :failure failure))

                   :else
                   (assoc-in settled
                             [:queries query]
                             {:phase   :failed
                              :failure failure}))]
    (finish-refreshes recorded query)))

(defn- forget-others
  "What another person left in the same browser is forgotten."
  [state email]
  (let [{:keys [place codec]} (:session kind->kept)
        before                (codec/decode codec (effect/kept state place))]
    (if (or (codec/invalid? before) (= email (:email before)))
      state
      (reduce #(effect/add %1 [:storage/remove %2])
              state
              (map place-of (disj (set (keys kind->kept)) :session))))))

(defn- remember
  [state
   kind
   value]
  (if-let [{:keys [place codec]} (kind->kept kind)]
    (-> (cond-> state
          (= :session kind) (forget-others (:email value))
          (= :session kind) (effect/dispatch [:session/known (:email value)]))
        (assoc :offline? false)
        (effect/save place (codec/encode codec value) nil))
    state))

(defn- recall
  "Returns what the browser keeps of a value, when the network failed."
  [state
   kind
   failure]
  (when-let [{:keys [place codec]} (kind->kept kind)]
    (when (failure/unreachable? failure)
      (let [value (codec/decode codec (effect/kept state place))]
        (when-not (codec/invalid? value)
          value)))))

(defn- show-recalled
  [state
   query
   value]
  (cond-> (settle (assoc state :offline? true) query {:value value})
    (= :session (first query)) (effect/dispatch [:session/known
                                                 (:email value)])))

(defn- try-later
  [state query]
  (let [{:keys [token wait-ms]} (get-in state [:queries query])]
    (-> state
        (assoc-in [:queries query :wait-ms] (* 2 wait-ms))
        (effect/add [:timer/start {:after-ms wait-ms
                                   :action   [:query/again query token]}]))))

(defn- answered
  [state
   query
   token
   {:keys [value failure]
    :as   outcome}]
  (let [kind                            (first query)
        {current :token :keys [wait-ms]} (get-in state [:queries query])
        recalled                        (when failure
                                          (recall state kind failure))]
    (cond
      (not= current token)
      state

      (nil? failure)
      (settle (remember state kind value) query outcome)

      recalled
      (show-recalled state query recalled)

      (and (failure/may-pass? failure) (<= wait-ms last-wait-ms))
      (try-later state query)

      :else
      (settle state query outcome))))

(defn- again
  [state
   query
   token]
  (if (= token (get-in state [:queries query :token]))
    (send-query state query)
    state))

;; When it is read.

(defn- forget-unwatched
  [state forget?]
  (update state
          :queries
          (fn [queries]
            (into {}
                  (remove (fn [[query _]]
                            (and (not (contains? (:watched state) query))
                                 (forget? query))))
                  queries))))

(defn- leave
  [state query]
  (finish-refreshes (cancel state query) query))

(defn watch
  "Starts the requests of what the screen needs now, and cancels the ones that
   nobody waits for.
   - state: the state
   - needed: the queries of the screen"
  [state needed]
  (let [watched (set needed)
        before  (or (:watched state) #{})]
    (if (= before watched)
      state
      (let [watching (reduce leave
                             (assoc state :watched watched)
                             (set/difference before watched))
            ;; A person who types a search leaves many behind.
            recent   (forget-unwatched watching #(old? watching %))]
        (reduce (fn [known query]
                  (if (and (old? known query) (not (reading? known query)))
                    (start known query)
                    known))
                recent
                (remove before (distinct needed)))))))

(defn refresh
  "Reads again everything that is on the screen, and forgets the rest.
   - state: the state
   - action: what to run once the new values are there, or nil"
  [state action]
  (let [watched (:watched state)
        known   (forget-unwatched state (constantly true))]
    (if (empty? watched)
      (cond-> known
        action (effect/dispatch action))
      (reduce start
              (update known :refreshes (fnil conj []) {:waiting watched
                                                       :action  action})
              watched))))

(defn refresh-old
  "Reads again what has been on the screen for a while.
   - state: the state"
  [state]
  (reduce start
          state
          (filter #(and (old? state %) (not (reading? state %)))
                  (:watched state))))

(defn retry-failed
  "Tries again everything that failed: the cause is usually the same.
   - state: the state"
  [state]
  (reduce start
          state
          (filter #(:failure (remote state %)) (:watched state))))

(defn forget-person
  "Forgets everything that the browser keeps of the services: the person is
   leaving, and the browser may be of somebody else.
   - state: the state"
  [state]
  (reduce #(effect/add %1 [:storage/remove %2])
          state
          (map :place (vals kind->kept))))

(def handlers
  "What this part of the state does for each action."
  {:query/answered (fn [state query outcome]
                     (answered state query (:token outcome) outcome))
   :query/again    again
   :query/retry    retry-failed})
