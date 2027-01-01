(ns fintrack.value.decimal
  "Whole numbers that stand for decimal ones, written as a person in Brazil
   reads them. No decimal number is involved."
  (:require
   [clojure.string :as str]))

(def ^:private largest-safe 9007199254740991)

(def ^:private between-groups #"\B(?=(?:\d{3})+$)")

(defn safe?
  "Whether a value is a whole number that JSON holds exactly.
   - value: any value"
  [value]
  (and (number? value)
       #?(:clj  (integer? value)
          :cljs (js/Number.isInteger value))
       (<= (- largest-safe) value largest-safe)))

(defn digits->whole
  "Returns the whole number of some digits, or nil when it is not exact.
   - digits: a text that has only digits"
  [digits]
  (let [whole (parse-long digits)]
    (when (safe? whole)
      whole)))

(defn padded-end
  "Returns a text with zeros after it.
   - digits: the text
   - size: how long it becomes"
  [digits size]
  (apply str digits (repeat (- size (count digits)) "0")))

(defn- padded-start
  [digits size]
  (str (apply str (repeat (- size (count digits)) "0")) digits))

(defn parts
  "Divides a whole number into the digits before and after the comma.
   - amount: a number that is not negative
   - places: how many digits come after the comma"
  [amount places]
  (let [digits (padded-start (str amount) (inc places))
        comma  (- (count digits) places)]
    [(subs digits 0 comma) (subs digits comma)]))

(defn grouped
  "Returns digits with a dot between the thousands.
   - digits: a text that has only digits"
  [digits]
  (str/replace digits between-groups "."))

(defn short-form
  "Writes a number without the zeros that say nothing, such as `0,435`.
   - amount: a number that is not negative
   - places: how many digits come after the comma"
  [amount places]
  (let [[whole decimals] (parts amount places)
        said             (str/replace decimals #"0+$" "")]
    (str (grouped whole)
         (when (seq said)
           (str "," said)))))
