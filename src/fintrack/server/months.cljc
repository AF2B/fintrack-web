(ns fintrack.server.months
  "What the services tell about a month: which ones exist, what changed since
   the last one and what is coming."
  (:require
   [fintrack.codec :as codec]
   [fintrack.http :as http]
   [fintrack.server.entries :as entries]))

(def months
  "The month of today, and every month that a person can open."
  (codec/object {:current codec/month
                 :months  (codec/many codec/month)}))

(def ^:private change-properties
  {:total-cents      codec/whole
   :previous-cents   codec/whole
   :difference-cents codec/whole})

(def changes
  "What changed since the month before. When the month is not over, both count
   only until the same day, `:until`."
  (codec/object {:previous-month codec/month
                 :until          (codec/optional codec/day)
                 :expense        (codec/object change-properties)
                 :categories     (codec/many
                                  (codec/object
                                   (assoc change-properties
                                          :category codec/text)))}))

(def forecast-month
  "A month that is coming, and how much there will be at its end."
  (codec/object {:month             codec/month
                 :summary           entries/summary
                 :accumulated-cents codec/whole}))

(def forecast
  "The next months, in `:months`."
  (codec/object {:months (codec/many forecast-month)}))

(def ^:private upcoming-expense
  (codec/object {:description  codec/text
                 :date         codec/day
                 :amount-cents codec/whole
                 :account      (codec/optional codec/text)
                 :recorded     codec/flag}))

(def ^:private statement-due
  (codec/object {:account         codec/text
                 :name            codec/text
                 :due-on          codec/day
                 :remaining-cents codec/whole
                 :overdue         (codec/or-else codec/flag false)}))

(def upcoming
  "What has to be paid in the next `:days`."
  (codec/object {:days       codec/whole
                 :expenses   (codec/many upcoming-expense)
                 :statements (codec/or-else (codec/many statement-due) [])}))

(defn- month-path
  [month]
  (str "/months/" month))

(def reading
  "Reads which months exist."
  (http/reading "/months" months))

(defn reading-changes
  "Reads what changed in a month.
   - month: the month"
  [month]
  (http/reading (str (month-path month) "/changes") changes))

(def reading-forecast
  "Reads what the next months look like."
  (http/reading "/months/forecast" forecast))

(def reading-upcoming
  "Reads what has to be paid soon."
  (http/reading "/transactions/upcoming" upcoming))

(defn closing
  "Freezes the entries of a month.
   - month: the month"
  [month]
  (http/sending :post (str (month-path month) "/close")))

(defn reopening
  "Lets the entries of a month change again.
   - month: the month"
  [month]
  (http/sending :post (str (month-path month) "/reopen")))

(defn file-path
  "Returns where the spreadsheet of a month is.
   - month: the month"
  [month]
  (str (month-path month) "/export"))

(defn report-path
  "Returns where the report of a month is.
   - month: the month"
  [month]
  (str "/reports/months/" month))
