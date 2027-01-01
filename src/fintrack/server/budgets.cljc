(ns fintrack.server.budgets
  "Limits of what a person means to spend in each category of a month."
  (:require
   [fintrack.codec :as codec]
   [fintrack.http :as http]))

(def ^:private code->status
  "How close the spending is to the limit."
  {"none"    :unlimited
   "ok"      :within
   "warning" :close
   "over"    :over})

(def statuses
  "Every status of a budget."
  (set (vals code->status)))

(def ^:private budget
  (codec/object {:category        (codec/object {:id    codec/text
                                                 :label codec/text
                                                 :icon  codec/text})
                 :limit-cents     codec/whole
                 :spent-cents     codec/whole
                 :remaining-cents codec/whole
                 :used-bp         codec/whole
                 :status          (codec/enumeration code->status)}))

(def budgets
  "The budgets of a month. The `:unplanned-cents` were spent in categories
   without a limit."
  (codec/object {:budgets (codec/many budget)
                 :summary (codec/object {:limit-cents     codec/whole
                                         :spent-cents     codec/whole
                                         :remaining-cents codec/whole
                                         :unplanned-cents codec/whole})}))

(def usual
  "What a person usually spends, from the last `:months` that had expenses."
  (codec/object {:months     codec/whole
                 :categories (codec/many
                              (codec/object {:category      codec/text
                                             :average-cents codec/whole}))}))

(defn- budgets-path
  [month]
  (str "/budgets/" month))

(defn reading
  "Reads the budgets of a month.
   - month: the month"
  [month]
  (http/reading (budgets-path month) budgets))

(defn reading-usual
  "Reads what a person usually spends.
   - month: the month"
  [month]
  (http/reading (str (budgets-path month) "/usual") usual))

(defn limiting
  "Changes the limit of a category. Zero takes the limit away.
   - month: the month
   - category: the category
   - limit-cents: the limit"
  [month
   category
   limit-cents]
  (http/with-body (http/sending :put (str (budgets-path month) "/" category))
    (codec/object {:limit-cents codec/whole})
    {:limit-cents limit-cents}))

(defn copying
  "Repeats the limits of the month before.
   - month: the month"
  [month]
  (http/sending :post (str (budgets-path month) "/copy")))
