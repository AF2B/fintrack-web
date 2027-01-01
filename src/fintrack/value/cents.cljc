(ns fintrack.value.cents
  "Amounts of money, as whole cents. The site shows them and never adds them
   up: the services do."
  (:require
   [clojure.string :as str]
   [fintrack.value.decimal :as decimal]))

(def ^:private decimal-places 2)

(def ^:private amount-pattern
  #"^(\d+|\d{1,3}(?:\.\d{3})+)(?:,(\d{1,2}))?$")

(def ^:private currency "R$")

(def ^:private minus-signs
  "The sign of the keyboard, and the one that a statement may have."
  #{"-" "−"})

(defn parse
  "Reads an amount that a person typed, such as `1.234,56`, `1234,5` or
   `R$ 10`. Returns nil when it is not one.
   - typed: the text"
  [typed]
  (let [text               (str/trim (str/replace-first typed currency ""))
        [_ reais decimals] (re-matches amount-pattern text)]
    (when reais
      (decimal/digits->whole
       (str (str/replace reais "." "")
            (decimal/padded-end (or decimals "") decimal-places))))))

(defn negated
  "Returns the amount with the opposite sign.
   - amount: the amount"
  [amount]
  (- 0 amount))

(defn parse-signed
  "Reads an amount that may start with a minus sign. An empty text is zero.
   - typed: the text"
  [typed]
  (cond
    (= "" typed)
    0

    (contains? minus-signs (subs typed 0 1))
    (some-> (parse (subs typed 1)) negated)

    :else
    (parse typed)))

(defn- unsigned
  [amount]
  (let [[reais decimals] (decimal/parts (abs amount) decimal-places)]
    (str (decimal/grouped reais) "," decimals)))

(defn- sign-of
  [amount]
  (when (neg? amount)
    "-"))

(defn write
  "Writes an amount in the form that `parse-signed` reads, such as `1.234,50`.
   - amount: the amount"
  [amount]
  (str (sign-of amount) (unsigned amount)))

(defn display
  "Writes an amount for a person to read, such as `R$ 1.234,50`.
   - amount: the amount"
  [amount]
  (str (sign-of amount) currency "\u00a0" (unsigned amount)))
