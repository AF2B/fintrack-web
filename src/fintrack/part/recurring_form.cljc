(ns fintrack.part.recurring-form
  "The form of an entry that repeats every month. Its window has the one that
   exists, `:recurring`, or the entry that starts to repeat, `:entry`, with what
   was `:typed` over it, or none of them."
  (:require
   [fintrack.server.recurring :as recurring]
   [fintrack.state.window :as window]
   [fintrack.ui.field :as field]
   [fintrack.ui.movement :as movement]
   [fintrack.ui.typed :as typed]
   [fintrack.ui.window :as form]
   [fintrack.value.calendar :as calendar]))

(def ^:private first-day 1)

(def ^:private last-day 31)

(defn opening
  "Returns the window of a new one, or of one that exists.
   - known: the one that exists, or nil"
  [known]
  {:kind      :recurring
   :recurring known
   :initial   known
   :day       (:day known first-day)})

(defn repeating
  "Returns the window that makes an entry repeat.
   - entry: the entry, which stays as the one of its month
   - typed: what was typed over it"
  [entry typed]
  {:kind    :recurring
   :entry   entry
   :initial typed
   :day     (calendar/day-of-month (:date typed))})

(defn- save
  [{:keys [recurring entry]} input]
  (if recurring
    (recurring/updating (:id recurring) input)
    (recurring/creating (:id entry) input)))

(def window
  "The description of the window."
  {:title  (fn [_ {:keys [recurring]}]
             (if recurring "Editar recorrente" "Novo recorrente"))

   :needs  (constantly [[:categories] [:accounts]])

   :notes  (fn [_ {:keys [entry]}]
             (when entry
               [(str "Fica em Compromissos, para lançar nos próximos meses. "
                     "O lançamento deste mês continua como está.")]))

   :fields (fn [state shown refused]
             (movement/view state
                            shown
                            refused
                            {:moment (field/number (field/named :day refused)
                                                   {:initial (:day shown)
                                                    :min     first-day
                                                    :max     last-day})}))

   :submit (fn [state shown written]
             (form/submit-checked
              state
              shown
              (typed/values written
                            (assoc movement/readers :day typed/whole))
              #(window/submit %1 shown (save shown %2))))})
