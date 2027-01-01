(ns fintrack.server.allowance
  "How much a person can spend today, and the whole account behind it."
  (:require
   [fintrack.codec :as codec]
   [fintrack.http :as http]))

(def ^:private code->cause
  "Why the money moves. The description of the last two is the name of a card."
  {"entry"     :planned
   "statement" :statement-due
   "transfer"  :card-transfer})

(def causes
  "Every reason for money to move."
  (set (vals code->cause)))

(def ^:private income
  (codec/object {:description  codec/text
                 :date         codec/day
                 :amount-cents codec/whole}))

(def ^:private movement
  (codec/object {:date         codec/day
                 :description  codec/text
                 :cause        (codec/enumeration code->cause)
                 :change-cents codec/whole
                 :recorded     codec/flag}))

(def allowance
  "How much can be spent. The `:missing-cents` are how far below zero the
   `:tightest-day` goes. The `:income` is what the person waits for, and the
   `:late` ones should be here, and do not count."
  (codec/object {:amount-cents   codec/whole
                 :missing-cents  codec/whole
                 :cash-cents     codec/whole
                 :reserved-cents codec/whole
                 :until          codec/day
                 :tightest-day   codec/day
                 :income         (codec/optional income)
                 :late           (codec/many income)
                 :movements      (codec/many movement)}))

(defn reading
  "Asks how much can be spent after an amount is put aside.
   - reserved-cents: the amount"
  [reserved-cents]
  (http/reading (http/with-query "/transactions/allowance"
                  [["reserved_cents" reserved-cents]])
                allowance))
