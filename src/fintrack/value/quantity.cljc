(ns fintrack.value.quantity
  "How much of a product was bought, in units or in kilograms: a whole number
   with four decimal places."
  (:require
   [clojure.string :as str]
   [fintrack.value.decimal :as decimal]))

(def ^:private decimal-places 4)

(def ^:private largest
  "What the services accept: 100,000 units."
  1000000000)

(def ^:private quantity-pattern #"^(\d{1,6})(?:[.,](\d{1,4}))?$")

(defn parse
  "Reads a quantity that a person typed, such as `2` or `0,435`. Returns nil
   when it is not one, when it is zero, or when the services do not accept it.
   - typed: the text"
  [typed]
  (let [[_ units decimals] (re-matches quantity-pattern (str/trim typed))]
    (when units
      (let [quantity (decimal/digits->whole
                      (str units
                           (decimal/padded-end (or decimals "")
                                               decimal-places)))]
        (when (<= 1 quantity largest)
          quantity)))))

(defn display
  "Writes a quantity, such as `0,435`.
   - quantity: the quantity"
  [quantity]
  (decimal/short-form quantity decimal-places))
