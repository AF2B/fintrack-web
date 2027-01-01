(ns fintrack.server.entries
  "Entries of the sheet: what came in and what went out."
  (:require
   [clojure.set :as set]
   [fintrack.codec :as codec]
   [fintrack.http :as http]))

(def ^:private code->direction
  {"saida"   :expense
   "entrada" :income})

(def direction->code
  "The code that the services use for each direction."
  (set/map-invert code->direction))

(def directions
  "Whether money goes out or comes in, the usual one first."
  [:expense :income])

(def direction
  "Whether money goes out or comes in."
  (codec/enumeration code->direction))

(def movement-properties
  "The properties of money that moves, whenever that happens."
  {:description  codec/text
   :category     codec/text
   :direction    direction
   :amount-cents codec/whole
   :note         codec/text
   :account      (codec/optional codec/text)})

(def entry-properties
  "The properties of money that moves on a day."
  (assoc movement-properties :date codec/day))

(def entry
  "Money that moves on a day."
  (codec/object entry-properties))

(def ^:private installment
  (codec/object {:plan-id codec/text
                 :number  codec/whole
                 :count   codec/whole}))

(def transaction
  "An entry that is recorded."
  (codec/object (assoc entry-properties
                       :id codec/text
                       :installment (codec/optional installment)
                       :has-receipt (codec/or-else codec/flag false)
                       :has-coupon (codec/or-else codec/flag false))))

(def summary
  "What a group of entries adds up to."
  (codec/object {:income-cents     codec/whole
                 :expense-cents    codec/whole
                 :balance-cents    codec/whole
                 :spending-rate-bp codec/whole}))

(def spent
  "What went to a category."
  (codec/object {:category    codec/text
                 :total-cents codec/whole
                 :share-bp    codec/whole}))

(def ^:private tag-total
  (codec/object {:tag           codec/text
                 :count         codec/whole
                 :income-cents  codec/whole
                 :expense-cents codec/whole}))

(def ^:private balance-point
  (codec/object {:date          codec/day
                 :balance-cents codec/whole}))

(def sheet
  "A month. The entries are the ones of the filter; everything else is of the
   whole month."
  (codec/object {:month        codec/month
                 :closed       codec/flag
                 :transactions (codec/many transaction)
                 :count        codec/whole
                 :summary      summary
                 :spending     (codec/many spent)
                 :tags         (codec/many tag-total)
                 :balance      (codec/many balance-point)}))

(def found
  "Entries of any month. The `:count` is of all of them, also of the ones left
   out."
  (codec/object {:transactions (codec/many transaction)
                 :count        codec/whole
                 :summary      summary}))

(def everything
  "The filter that leaves nothing out. A filter has what to look for. Its
   `:account` is nil for any of them, `without-account`, or an identifier."
  {:search    ""
   :tag       ""
   :account   nil
   :category  nil
   :direction nil
   :from      nil
   :to        nil})

(def without-account
  "What the services call the entries without an account."
  "none")

(defn filtering?
  "Whether a filter leaves something out.
   - looked-for: the filter"
  [looked-for]
  (not= everything looked-for))

(defn- filter-query
  [looked-for]
  (let [{:keys [search tag account category from to]} looked-for]
    [["search" search]
     ["tag" tag]
     ["account" account]
     ["category" category]
     ["direction" (direction->code (:direction looked-for))]
     ["from" from]
     ["to" to]]))

(defn reading-sheet
  "Reads a month.
   - month: the month
   - looked-for: the filter"
  [month looked-for]
  (http/reading (http/with-query "/transactions"
                  (into [["month" month]]
                        (filter-query looked-for)))
                sheet))

(defn searching
  "Looks for entries in every month.
   - looked-for: the filter"
  [looked-for]
  (http/reading (http/with-query "/transactions/search"
                  (filter-query looked-for))
                found))

(defn reading-statement
  "Reads the entries of a statement of a credit card.
   - card-id: the account of the card
   - closes-on: the day when the statement closes"
  [card-id closes-on]
  (http/reading (str "/accounts/" card-id "/statements/" closes-on) found))

(defn creating
  "Records an entry. The answer has its `:id`.
   - request-key: names the request
   - written: the entry"
  [request-key written]
  (-> (http/reading "/transactions" (codec/object {:id codec/text}))
      (assoc :method :post
             :key request-key)
      (http/with-body entry written)))

(defn updating
  "Changes an entry.
   - id: the entry
   - written: the entry, as it becomes"
  [id written]
  (http/with-body (http/sending :put (str "/transactions/" id)) entry written))

(def ^:private ids-of (codec/many codec/text))

(defn- about-many
  [path
   codec
   value]
  (http/with-body (http/sending :post path) (codec/object codec) value))

(defn recategorizing
  "Changes the category of several entries.
   - category: the category
   - ids: the entries"
  [category ids]
  (about-many "/transactions/category"
              {:ids      ids-of
               :category codec/text}
              {:ids      ids
               :category category}))

(defn assigning
  "Puts several entries in an account, or takes them out of any.
   - account: the account, or nil
   - ids: the entries"
  [account ids]
  (about-many "/transactions/account"
              {:ids     ids-of
               :account (codec/optional codec/text)}
              {:ids     ids
               :account account}))

(defn removing
  "Removes several entries.
   - ids: the entries"
  [ids]
  (about-many "/transactions/delete" {:ids ids-of} {:ids ids}))

(defn restoring
  "Takes back entries that were removed.
   - ids: the entries"
  [ids]
  (about-many "/transactions/restore" {:ids ids-of} {:ids ids}))

(def clearing
  "Removes every entry of the open months."
  (http/sending :delete "/transactions"))

(def ^:private reviewed-entry
  (codec/object (assoc entry-properties
                       :repeats (codec/optional codec/text)
                       :closed codec/flag
                       :unknown-account
                       (codec/optional
                        (codec/object {:name codec/text
                                       :note codec/text})))))

(def review
  "Entries that come from a file, which a person reviews before they are
   recorded. One that `:repeats` another has the description of it. The
   `:unknown-account` is one that only the file knows, with the note that the
   entry keeps once the account exists."
  (codec/object {:entries (codec/many reviewed-entry)}))

(defn reviewing
  "Reads files, and records nothing.
   - files: the files"
  [files]
  (assoc (http/reading "/transactions/review" review)
         :method :post
         :files files))

(defn recording-batch
  "Records all the entries, or none.
   - request-key: names the request
   - entries: the entries"
  [request-key entries]
  (assoc (about-many "/transactions/batch"
                     {:entries (codec/many entry)}
                     {:entries entries})
         :key request-key))
