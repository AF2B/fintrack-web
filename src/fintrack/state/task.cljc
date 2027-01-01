(ns fintrack.state.task
  "Changes that a person asked for. Each one has an identifier, which tells the
   part of the screen that shows how it goes: it is running, it failed or there
   is nothing to say. Asking for it again while it runs does nothing."
  (:require
   [fintrack.state.effect :as effect]
   [fintrack.state.query :as query]))

(defn running?
  "Whether a task is going on.
   - state: the state
   - id: the task"
  [state id]
  (some? (get-in state [:tasks id :token])))

(defn failure
  "Returns why a task did not work, or nil.
   - state: the state
   - id: the task"
  [state id]
  (get-in state [:tasks id :failure]))

(defn clear
  "Forgets how a task went. If it is running, nothing else happens when it ends.
   - state: the state
   - id: the task"
  [state id]
  (update state :tasks dissoc id))

(defn clear-group
  "Forgets the tasks whose identifiers start in the same way.
   - state: the state
   - start: how they start"
  [state start]
  (update state
          :tasks
          (fn [tasks]
            (into {}
                  (remove (fn [[id _]]
                            (= start (take (count start) id))))
                  tasks))))

(defn fail
  "Says why a task did not work.
   - state: the state
   - id: the task
   - cause: the failure"
  [state
   id
   cause]
  (assoc-in state [:tasks id] {:failure cause}))

(defn run
  "Starts a task, unless it is running already.
   - state: the state
   - id: the task
   - change: a map of the `:request`, of the action `:done`, which receives the
     value of the answer, and of the action `:failed`, which receives the
     failure: without it, the failure is shown. With `:changes?`, everything on
     the screen is read again before the task ends, because all of it comes from
     the same entries. A failed one too: it may have been recorded before the
     answer got lost"
  [state
   id
   change]
  (if (running? state id)
    state
    (let [sent (effect/send-request state
                                    (:request change)
                                    [:task/answered id change])]
      (assoc-in sent [:tasks id] {:token (:last-token sent)}))))

(defn- finished
  [state
   id
   token
   done
   value]
  (if (= token (get-in state [:tasks id :token]))
    (cond-> (clear state id)
      done (effect/dispatch (conj done value)))
    state))

(defn- broken
  [state
   id
   token
   {:keys [changes? failed]}
   cause]
  (let [refreshing (cond-> state
                     changes? (query/refresh nil))]
    (cond
      (not= token (get-in state [:tasks id :token]))
      refreshing

      failed
      (effect/dispatch (clear refreshing id) (conj failed cause))

      :else
      (fail refreshing id cause))))

(defn- answered
  [state
   id
   {:keys [changes? done]
    :as   change}
   outcome]
  (let [{:keys [token value]} outcome]
    (cond
      (:failure outcome)
      (broken state id token change (:failure outcome))

      changes?
      (query/refresh state [:task/finished id token done value])

      :else
      (finished state id token done value))))

(def handlers
  "What this part of the state does for each action."
  {:task/run      run
   :task/answered answered
   :task/finished finished})
