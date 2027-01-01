(ns fintrack.server.prices
  "How the prices of what a person buys change, from the fiscal coupons: by
   themselves, beside the official index, and in each store."
  (:require
   [fintrack.codec :as codec]
   [fintrack.http :as http]))

(def ^:private price
  (codec/object {:amount-cents codec/whole
                 :store        codec/text
                 :date         codec/day}))

(def ^:private product
  (codec/object {:description codec/text
                 :unit        codec/text
                 :days        codec/whole
                 :first       price
                 :latest      price
                 :cheapest    price
                 :change-bp   codec/whole}))

(def prices
  "The products, each one with on how many `:days` it was bought. The basket
   has the ones bought more than once, at the first and at the last price."
  (codec/object {:basket   (codec/object {:count        codec/whole
                                          :before-cents codec/whole
                                          :now-cents    codec/whole
                                          :change-bp    codec/whole})
                 :products (codec/many product)}))

(def reading
  "Reads the prices."
  (http/reading "/transactions/prices" prices))

(def official
  "How much the official index changed in each of the last months."
  (codec/many (codec/object {:month     codec/month
                             :change-bp codec/whole})))

(def reading-official
  "Reads the official index."
  (http/reading "/coupons/official-inflation" official))

(def ^:private basket
  (codec/object
   {:before-cents codec/whole
    :now-cents    codec/whole
    :change-bp    codec/whole
    :official     (codec/optional
                   (codec/object {:amount-cents codec/whole
                                  :change-bp    codec/whole
                                  :until        codec/month}))}))

(def ^:private change
  (codec/object {:description    codec/text
                 :unit           codec/text
                 :first          price
                 :latest         price
                 :increase-cents codec/whole
                 :change-bp      codec/whole}))

(def inflation
  "How much more a person pays for the same purchase. There is no `:basket`
   while the products that can be compared are fewer than `:needed`. The
   products that weigh the most come first. The `:official` is what the basket
   would cost if its prices had followed the official index."
  (codec/object {:count       codec/whole
                 :needed      codec/whole
                 :needed-days codec/whole
                 :basket      (codec/optional basket)
                 :products    (codec/many change)}))

(defn comparing
  "Compares what the person paid with an index. It records nothing.
   - index: the official index, or an empty one"
  [index]
  (-> (http/reading "/transactions/inflation" inflation)
      (assoc :method :post)
      (http/with-body (codec/object {:index official}) {:index index})))

(def ^:private item-properties
  {:description codec/text
   :unit        codec/text
   :quantity-e4 codec/whole})

(def ^:private item (codec/object item-properties))

(def shopping-list
  "What a person wants to buy, and what going to each store costs."
  (codec/object {:items           (codec/many item)
                 :trip-cost-cents codec/whole}))

(def ^:private line
  (codec/object (assoc item-properties
                       :price price
                       :cost-cents codec/whole)))

(def ^:private plan
  (codec/object {:stores      (codec/many codec/text)
                 :lines       (codec/many line)
                 :missing     (codec/many item)
                 :goods-cents codec/whole
                 :trips-cents codec/whole
                 :total-cents codec/whole}))

(def shopping
  "Where a list costs less: the best of the `:plans` comes first. What only
   other stores had is `:missing` in a plan, and what has no price in any store
   is `:unknown`."
  (codec/object {:plans   (codec/many plan)
                 :unknown (codec/many item)}))

(defn planning
  "Compares the stores. It records nothing.
   - wanted: the shopping list"
  [wanted]
  (-> (http/reading "/transactions/shopping" shopping)
      (assoc :method :post)
      (http/with-body shopping-list wanted)))
