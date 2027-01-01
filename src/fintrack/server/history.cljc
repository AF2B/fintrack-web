(ns fintrack.server.history
  "Months that are closed and files that were imported, side by side."
  (:require
   [fintrack.codec :as codec]
   [fintrack.http :as http]
   [fintrack.server.entries :as entries]))

(def ^:private code->origin
  "How a period got into the history."
  {"fechamento" :closed-month
   "importacao" :imported-file})

(def origins
  "Every origin of a period."
  (set (vals code->origin)))

(def ^:private archive
  (codec/object {:id            codec/text
                 :name          codec/text
                 :origin        (codec/enumeration code->origin)
                 :month         (codec/optional codec/month)
                 :registered-on codec/day
                 :summary       entries/summary
                 :count         codec/whole}))

(def ^:private month-history
  (codec/object {:month             codec/month
                 :summary           entries/summary
                 :spending          (codec/many entries/spent)
                 :accumulated-cents codec/whole}))

(def ^:private year-history
  (codec/object {:year                  codec/whole
                 :month-count           codec/whole
                 :summary               entries/summary
                 :monthly-income-cents  codec/whole
                 :monthly-expense-cents codec/whole}))

(def history
  "Everything that is closed, in periods, months and years."
  (codec/object {:archives (codec/many archive)
                 :months   (codec/many month-history)
                 :years    (codec/many year-history)
                 :summary  entries/summary
                 :spending (codec/many entries/spent)
                 :count    codec/whole}))

(def file-path
  "Where the spreadsheet of the history is."
  "/archives/export")

(def report-path
  "Where the report of the history is."
  "/reports/history")

(def reading
  "Reads the history."
  (http/reading "/archives" history))

(defn importing
  "Adds the entries of files to the history. The sheet stays as it is.
   - files: the files"
  [files]
  (assoc (http/sending :post "/archives") :files files))

(defn removing
  "Removes a period.
   - id: the period"
  [id]
  (http/sending :delete (str "/archives/" id)))

(def clearing
  "Removes every period."
  (http/sending :delete "/archives"))
