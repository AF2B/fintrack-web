(ns fintrack.server.recurring
  "Entries that repeat every month."
  (:require
   [fintrack.codec :as codec]
   [fintrack.http :as http]
   [fintrack.server.entries :as entries]))

(def ^:private input-properties
  (assoc entries/movement-properties :day codec/whole))

(def recurring
  "The entries that repeat. One that ends has its `:last-month`."
  (codec/many (codec/object (assoc input-properties
                                   :id codec/text
                                   :last-month
                                   (codec/optional codec/month)))))

(def reading
  "Reads the entries that repeat."
  (http/reading "/recurring" recurring))

(def reading-summary
  "Reads what the entries that repeat add up to in a month."
  (http/reading "/recurring/summary" entries/summary))

(defn- recurring-path
  [id]
  (str "/recurring/" id))

(defn creating
  "Creates an entry that repeats.
   - source: the entry that starts to repeat, which is already the one of its
     month, or nil
   - input: what a person tells about it"
  [source input]
  (http/with-body (http/sending :post "/recurring")
    (codec/object (assoc input-properties
                         :source (codec/optional codec/text)))
    (assoc input :source source)))

(defn updating
  "Changes an entry that repeats.
   - id: the entry
   - input: what a person tells about it"
  [id input]
  (http/with-body (http/sending :put (recurring-path id))
    (codec/object input-properties)
    input))

(defn removing
  "Removes an entry that repeats.
   - id: the entry"
  [id]
  (http/sending :delete (recurring-path id)))

(defn- applying-at
  [path month]
  (assoc (http/reading (http/with-query (str path "/apply") [["month" month]])
                       (codec/object {:created codec/whole}))
         :method :post))

(defn applying-all
  "Creates the entries of a month. The answer has how many were `:created`: one
   that the month already has is skipped.
   - month: the month"
  [month]
  (applying-at "/recurring" month))

(defn applying-one
  "Creates the entry of a month from a single one that repeats.
   - month: the month
   - id: the entry that repeats"
  [month id]
  (applying-at (recurring-path id) month))
