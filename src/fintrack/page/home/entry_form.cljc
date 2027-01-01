(ns fintrack.page.home.entry-form
  "The form of an entry. One that exists can also be the start of a new one, or
   of one that repeats. The `:origin` of its window is one of `origins`."
  (:require
   [fintrack.failure :as failure]
   [fintrack.part.recurring-form :as recurring-form]
   [fintrack.server.entries :as entries]
   [fintrack.state.effect :as effect]
   [fintrack.state.months :as months]
   [fintrack.state.outbox :as outbox]
   [fintrack.state.task :as task]
   [fintrack.state.window :as window]
   [fintrack.ui.field :as field]
   [fintrack.ui.movement :as movement]
   [fintrack.ui.typed :as typed]
   [fintrack.ui.window :as form]
   [fintrack.value.calendar :as calendar]))

(def ^:private origin->title
  {:blank    "Novo lançamento"
   :existing "Editar lançamento"
   :copied   "Novo lançamento"
   ;; One that is only in this browser.
   :kept     "Editar lançamento guardado"})

(def origins
  "Every start of the form."
  (set (keys origin->title)))

(defn blank
  "Returns the window of a new entry.
   - day: the day that it starts with"
  [day]
  {:kind   :entry
   :origin :blank
   :date   day})

(defn existing
  "Returns the window that changes an entry.
   - entry: the entry"
  [entry]
  {:kind    :entry
   :origin  :existing
   :entry   entry
   :initial entry
   :date    (:date entry)})

(defn- copied
  [entry]
  (assoc (existing entry) :origin :copied))

(defn kept
  "Returns the window that changes an entry that waits for the network.
   - one: the entry and its key"
  [one]
  (let [{:keys [entry]} one]
    (assoc (existing entry)
           :origin :kept
           ;; It may have arrived before the network failed.
           :kept-key (:key one))))

(def ^:private readers
  (assoc movement/readers :date typed/day))

(defn- uses
  "An installment has its own way of repeating."
  [_ {:keys [id origin entry]}]
  (when (= :existing origin)
    (cond-> [{:label  "Fazer uma cópia"
              :action [:entry/copy id]}]
      (nil? (:installment entry)) (conj {:label  "Repetir todo mês"
                                         :action [:entry/repeat id]}))))

(defn- change-existing
  [state
   {:keys [entry]
    :as   window}
   written]
  (task/run state
            (window/task-of window)
            {:request  (entries/updating (:id entry) written)
             :changes? true
             :done     [:entry/changed (:id window) written]}))

(defn- record
  "Records a new entry and shows its month. Without a network the entry waits in
   this browser, and the month on the screen stays: the other one cannot be
   read."
  [state
   {:keys [id kept-key]
    :as   window}
   written]
  (let [one {:key   (or kept-key id)
             :entry written}]
    (task/run state
              (window/task-of window)
              {:request  (outbox/creating one)
               :changes? true
               :done     [:entry/recorded id one]
               :failed   [:entry/unrecorded id one]})))

(defn- changed
  [state
   id
   written
   _]
  (-> state
      (months/choose (calendar/month-of (:date written)))
      (window/close id)))

(defn- recorded
  [state
   id
   one
   _]
  (-> state
      (outbox/discard (:key one) nil)
      (changed id (:entry one) nil)))

(defn- unrecorded
  [state
   id
   one
   cause]
  (if (failure/unreachable? cause)
    (outbox/add state one [:entry/kept id cause])
    (task/fail state (window/task-of {:id id}) cause)))

(defn- keep-or-fail
  [state
   id
   cause
   accepted?]
  (if accepted?
    (window/close (assoc state :offline? true) id)
    (task/fail state (window/task-of {:id id}) cause)))

(defn- copy
  "The day is what a copy changes the most."
  [state
   id
   _]
  (let [{:keys [entry]} (window/by-id state id)]
    (-> state
        (window/close id)
        (window/open (copied entry))
        (effect/add [:focus/on (field/identifier :date)]))))

(defn- start-repeating
  [state
   id
   written]
  (let [{:keys [entry]
         :as   window} (window/by-id state id)]
    (form/submit-checked state
                         window
                         (typed/values written readers)
                         #(-> %1
                              (window/close id)
                              (window/open
                               (recurring-form/repeating entry %2))))))

(def window
  "The description of the window."
  {:title  (fn [_ {:keys [origin]}]
             (origin->title origin))

   :needs  (constantly [[:categories] [:accounts]])

   :notes  (fn [_ {:keys [origin]}]
             (when (= :copied origin)
               [(str "Mude o que for diferente e salve. O lançamento original "
                     "continua como está.")]))

   :fields (fn [state shown refused]
             (movement/view state
                            shown
                            refused
                            {:moment (field/day (field/named :date refused)
                                                (:date shown))}))

   :extras uses

   :submit (fn [state shown written]
             (form/submit-checked state
                                  shown
                                  (typed/values written readers)
                                  (fn [checked entry]
                                    (if (= :existing (:origin shown))
                                      (change-existing checked shown entry)
                                      (record checked shown entry)))))})

(def handlers
  "What the form does for each action."
  {:entry/changed    changed
   :entry/recorded   recorded
   :entry/unrecorded unrecorded
   :entry/kept       keep-or-fail
   :entry/copy       copy
   :entry/repeat     start-repeating})
