(ns fintrack.server.plans
  "Purchases split over months."
  (:require
   [fintrack.codec :as codec]
   [fintrack.http :as http]
   [fintrack.server.entries :as entries]))

(def ^:private plan
  (codec/object {:id                codec/text
                 :description       codec/text
                 :category          codec/text
                 :total-cents       codec/whole
                 :count             codec/whole
                 :paid-count        codec/whole
                 :remaining-count   codec/whole
                 :remaining-cents   codec/whole
                 :next-month        codec/month
                 :next-amount-cents codec/whole
                 :account           (codec/optional codec/text)}))

(def plans
  "Every plan, and what they ask for together."
  (codec/object {:plans                (codec/many plan)
                 :committed-cents      codec/whole
                 :committed-soon-cents codec/whole
                 :soon-months          codec/whole}))

(def reading
  "Reads the plans."
  (http/reading "/installment-plans" plans))

(def ^:private purchase
  (codec/object (assoc entries/entry-properties :installments codec/whole)))

(defn creating
  "Splits a purchase over some months, the first one on the day of the entry.
   - request-key: names the request
   - installments: over how many months
   - entry: the purchase"
  [request-key
   installments
   entry]
  (assoc (http/with-body (http/sending :post "/installment-plans")
           purchase
           (assoc entry :installments installments))
         :key request-key))

(defn- plan-path
  [id]
  (str "/installment-plans/" id))

(defn settling
  "Pays today everything that is left.
   - id: the plan"
  [id]
  (http/sending :post (str (plan-path id) "/settle")))

(defn anticipating
  "Pays today the next installment. The services refuse when the plan has
   another number of installments left than the one on the screen: trying again
   never pays a second one.
   - found: the plan, as the screen shows it"
  [found]
  (let [{:keys [id remaining-count]} found]
    (http/sending :post
                  (http/with-query (str (plan-path id) "/anticipate")
                    [["remaining" remaining-count]]))))

(defn removing
  "Removes a plan.
   - id: the plan"
  [id]
  (http/sending :delete (plan-path id)))
