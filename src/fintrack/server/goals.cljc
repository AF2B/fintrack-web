(ns fintrack.server.goals
  "Goals, and the money put aside for them."
  (:require
   [clojure.set :as set]
   [fintrack.codec :as codec]
   [fintrack.http :as http]))

(def ^:private code->kind
  {"reserva"      :reserve
   "compra"       :purchase
   "divida"       :debt
   "investimento" :investment})

(def kind->code
  "The code that the services use for each kind."
  (set/map-invert code->kind))

(def kinds
  "What the money may be for, in the order of the site."
  [:reserve :purchase :debt :investment])

(def ^:private code->status
  {"completed"   :completed
   "overdue"     :overdue
   "at_risk"     :at-risk
   "attention"   :attention
   "in_progress" :in-progress})

(def status->code
  "The code that the services use for each status."
  (set/map-invert code->status))

(def statuses
  "How a goal may be going."
  (set (vals code->status)))

(def ^:private input-properties
  {:name          codec/text
   :kind          (codec/enumeration code->kind)
   :target-cents  codec/whole
   :saved-cents   codec/whole
   :monthly-cents codec/whole
   :deadline      (codec/optional codec/month)})

(def ^:private goal
  (codec/object (assoc input-properties
                       :id codec/text
                       :remaining-cents codec/whole
                       :progress-bp codec/whole
                       :projected-month (codec/optional codec/month)
                       :required-monthly-cents codec/whole
                       :status (codec/enumeration code->status))))

(def goals
  "Every goal. The `:projected-month` is when one will be done at this pace,
   and the `:required-monthly-cents` are what its deadline asks for. In the
   summary, the `:left-this-month-cents` are what the monthly amounts still ask
   for."
  (codec/object {:goals   (codec/many goal)
                 :summary (codec/object
                           {:count                 codec/whole
                            :completed             codec/whole
                            :at-risk               codec/whole
                            :target-cents          codec/whole
                            :saved-cents           codec/whole
                            :remaining-cents       codec/whole
                            :monthly-cents         codec/whole
                            :left-this-month-cents codec/whole})}))

(def contributions
  "Money that a person put aside for a goal."
  (codec/many (codec/object {:id           codec/text
                             :amount-cents codec/whole
                             :date         codec/day})))

(def file-path
  "Where the spreadsheet of the goals and of the budgets is."
  "/goals/file")

(def reading
  "Reads the goals."
  (http/reading "/goals" goals))

(defn- goal-path
  [id]
  (str "/goals/" id))

(defn- contribution-path
  [goal-id id]
  (str (goal-path goal-id) "/contributions/" id))

(defn creating
  "Creates a goal.
   - request-key: names the request
   - input: what a person tells about it"
  [request-key input]
  (assoc (http/with-body (http/sending :post "/goals")
           (codec/object input-properties)
           input)
         :key request-key))

(defn updating
  "Changes a goal.
   - id: the goal
   - seen-saved-cents: what was saved when the person opened the goal, so that
     a contribution made since then is not lost
   - input: what a person tells about it"
  [id
   seen-saved-cents
   input]
  (http/with-body (http/sending :put (goal-path id))
    (codec/object (assoc input-properties :seen-saved-cents codec/whole))
    (assoc input :seen-saved-cents seen-saved-cents)))

(defn removing
  "Removes a goal.
   - id: the goal"
  [id]
  (http/sending :delete (goal-path id)))

(defn contributing
  "Puts money aside. The same identifier never counts twice.
   - goal-id: the goal
   - id: the identifier of the contribution
   - amount-cents: how much"
  [goal-id
   id
   amount-cents]
  (http/with-body (http/sending :put (contribution-path goal-id id))
    (codec/object {:amount-cents codec/whole})
    {:amount-cents amount-cents}))

(defn reading-contributions
  "Reads the contributions of a goal.
   - goal-id: the goal"
  [goal-id]
  (http/reading (str (goal-path goal-id) "/contributions") contributions))

(defn removing-contribution
  "Takes back money that was put aside.
   - goal-id: the goal
   - id: the contribution"
  [goal-id id]
  (http/sending :delete (contribution-path goal-id id)))

(defn importing
  "Takes goals and budgets from a spreadsheet.
   - file: the file"
  [file]
  (assoc (http/sending :post file-path) :file file))
