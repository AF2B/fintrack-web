(ns fintrack.program
  "The whole site as a function: an action takes one state to the next, and
   says what the browser has to do. The pages only add their own actions and
   windows to it."
  (:require
   [fintrack.page.accounts :as accounts]
   [fintrack.page.charts :as charts]
   [fintrack.page.commitments :as commitments]
   [fintrack.page.goals :as goals]
   [fintrack.page.history :as history]
   [fintrack.page.home :as home]
   [fintrack.page.journal :as journal]
   [fintrack.page.prices :as prices]
   [fintrack.page.settings :as settings]
   [fintrack.page.simulation :as simulation]
   [fintrack.route :as route]
   [fintrack.state.decisions :as decisions]
   [fintrack.state.effect :as effect]
   [fintrack.state.months :as months]
   [fintrack.state.outbox :as outbox]
   [fintrack.state.query :as query]
   [fintrack.state.shopping :as shopping]
   [fintrack.state.task :as task]
   [fintrack.ui.chart :as chart]
   [fintrack.ui.movement :as movement]
   [fintrack.ui.window :as window]))

(def page->description
  "What each page is:

   - `:start`, a function that prepares the state when a person arrives;
   - `:needs`, a function that returns the queries of what it shows;
   - `:follow`, a function that runs after every action, for what depends on
     the values that just arrived;
   - `:view`, which draws it."
  {:home        home/page
   :commitments commitments/page
   :simulation  simulation/page
   :accounts    accounts/page
   :charts      charts/page
   :prices      prices/page
   :goals       goals/page
   :history     history/page
   :journal     journal/page
   :settings    settings/page})

(defn- joined
  "Puts maps together. Two pages may share a part, but two values for the same
   key are a defect: one would be lost in silence."
  [& parts]
  (apply merge-with
         (fn [one other]
           (if (identical? one other)
             one
             (throw (ex-info "Defined twice" {:values [one other]}))))
         parts))

(def windows
  "Every kind of window."
  (joined window/shared
          home/windows
          commitments/windows
          simulation/windows
          accounts/windows
          prices/windows
          goals/windows
          settings/windows))

(defn page-of
  "Returns the description of the page on the screen, or nil when its address
   does not exist.
   - state: the state"
  [state]
  (page->description (route/page-at (:path state))))

(defn- show
  "Goes to an address. What a person was doing on the other page ends, except
   for the changes that are on their way."
  [state path]
  (if (= path (:path state))
    state
    (let [arrived (assoc state
                         :path path
                         :page {}
                         :tasks {}
                         :windows [])
          start   (:start (page-of arrived) identity)]
      (start arrived))))

(defn- open-site
  [state path]
  (outbox/keep-sending (show state path)))

(defn- come-back
  "What is on the screen may be old."
  [state]
  (outbox/send-waiting (query/refresh-old state)))

(defn- know-person
  [state email]
  (-> state
      (outbox/welcome email)
      (effect/dispatch [:shopping/open email])))

(def handlers
  "What the site does for each action: a function of the state and of the rest
   of the action, which returns the next state."
  (joined chart/handlers
          months/handlers
          movement/handlers
          outbox/handlers
          query/handlers
          shopping/handlers
          task/handlers
          (window/handlers windows)
          accounts/handlers
          commitments/handlers
          goals/handlers
          history/handlers
          home/handlers
          journal/handlers
          settings/handlers
          simulation/handlers
          {:site/open      open-site
           :site/return    come-back
           :site/leave     query/forget-person
           :route/show     show
           :route/follow   #(effect/add %1 [:route/go %2])
           :session/known  know-person}))

(def start
  "The state before the first action."
  {:decisions decisions/start
   :effects   []
   :outbox    {:person   nil
               :waiting  []
               :refused  {}
               :sending? false}
   :page      {}
   :path      nil
   :queries   {}
   :tasks     {}
   :windows   []})

(defn- handle
  [state [kind & arguments]]
  (if-let [handler (handlers kind)]
    (apply handler state arguments)
    (throw (ex-info "Unknown action" {:kind kind}))))

(defn- dispatch?
  [[kind]]
  (= :action/dispatch kind))

(defn- run-dispatched
  "Runs the actions that other actions asked for, in order."
  [state]
  (if-let [[_ action :as found] (first (filter dispatch? (:effects state)))]
    (let [[before after] (split-with #(not= found %) (:effects state))]
      (recur (handle (assoc state :effects (into (vec before) (rest after)))
                     action)))
    state))

(defn- needs-of-windows
  [state]
  (mapcat (fn [{:keys [kind]
                :as   shown}]
            (when-let [needs (:needs (windows kind))]
              (needs state shown)))
          (:windows state)))

(defn- keep-up
  "Lets the page follow what changed, and asks for what the screen needs now."
  [state]
  (let [{:keys [follow needs]} (page-of state)
        followed               (cond-> state
                                 follow follow)]
    (query/watch followed
                 (concat [[:session]]
                         (when needs
                           (needs followed))
                         (needs-of-windows followed)))))

(defn- settle
  "Leaving a value may end what waited for it, which may ask for other
   actions."
  [state]
  (let [settled (keep-up (run-dispatched state))]
    (if (some dispatch? (:effects settled))
      (recur settled)
      settled)))

(defn step
  "Takes the state to the next one. What the browser has to do is in its
   `:effects`, in order.
   - state: the state
   - world: what an action may know about the world
   - action: the action: a vector of its kind and of what it needs"
  [state
   world
   action]
  (settle (handle (assoc state
                         :effects []
                         :world world)
                  action)))
