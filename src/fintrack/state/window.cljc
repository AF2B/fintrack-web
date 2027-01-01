(ns fintrack.state.window
  "The windows over the page, the one on top last. Each one is a map of its
   `:id`, which also names its request so that trying again never records twice,
   its `:kind`, and what its kind needs."
  (:require
   [fintrack.state.effect :as effect]
   [fintrack.state.task :as task]))

(defn task-of
  "Returns the identifier of the task of a window.
   - window: the window, or a map with its `:id`"
  [window]
  [:window (:id window)])

(defn open
  "Opens a window.
   - state: the state
   - window: a map of its `:kind` and of what it needs"
  [state window]
  (update state
          :windows
          (fnil conj [])
          (assoc window :id (effect/fresh-id state))))

(defn by-id
  "Returns a window, or nil when it is gone.
   - state: the state
   - id: the window"
  [state id]
  (first (filter #(= id (:id %)) (:windows state))))

(defn change
  "Changes a window, when it is still there.
   - state: the state
   - id: the window
   - how: a function of the window
   - arguments: what else the function needs"
  [state
   id
   how
   &
   arguments]
  (update state
          :windows
          (partial mapv
                   #(if (= id (:id %))
                      (apply how % arguments)
                      %))))

(defn close
  "Closes a window.
   - state: the state
   - id: the window"
  [state id]
  (-> state
      (update :windows (partial filterv #(not= id (:id %))))
      (task/clear-group (task-of {:id id}))))

(defn submit
  "Sends the change of a window, which closes once everything on the screen is
   read again.
   - state: the state
   - window: the window
   - request: the request"
  [state
   window
   request]
  (task/run state
            (task-of window)
            {:request  request
             :changes? true
             :done     [:window/recorded (:id window)]}))

(def handlers
  "What this part of the state does for each action."
  {:window/open     open
   :window/close    close
   :window/recorded (fn [state id _] (close state id))})
