(ns fintrack.ui.typed
  "Reads what a person typed in a form, which is a map of texts by the code of
   each field. A reader is a function of the text of a field, which returns the
   value or `wrong`."
  (:require
   [clojure.string :as str]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]
   [fintrack.value.quantity :as quantity]))

(def wrong
  "What a reader gives for a text that is not a value."
  ::wrong)

(def ^:private whole-pattern #"^\d{1,9}$")

(defn code-of
  "Returns the name of a field in the services: the one of `:amount-cents` is
   `amount_cents`.
   - field: the field"
  [field]
  (str/replace (name field) "-" "_"))

(defn- or-wrong
  [value]
  (if (nil? value)
    wrong
    value))

(defn text
  "Reads a text, as it is.
   - written: the text"
  [written]
  written)

(defn optional-text
  "Reads a text that may be empty, which gives nil: an account, or nothing.
   - written: the text"
  [written]
  (when-not (= "" written)
    written))

(defn amount
  "Reads an amount above zero.
   - written: the text"
  [written]
  (let [found (cents/parse written)]
    (if (and found (pos? found))
      found
      wrong)))

(defn amount-or-zero
  "Reads an amount of a field that may stay empty.
   - written: the text"
  [written]
  (if (= "" written)
    0
    (or-wrong (cents/parse written))))

(defn optional-amount
  "Reads an amount above zero of a field that may stay empty, which gives nil.
   - written: the text"
  [written]
  (when-not (= "" written)
    (amount written)))

(defn signed-amount
  "Reads an amount that may be a debt. Nothing typed is zero.
   - written: the text"
  [written]
  (or-wrong (cents/parse-signed written)))

(defn whole
  "Reads a whole number.
   - written: the text"
  [written]
  (if (re-matches whole-pattern written)
    (parse-long written)
    wrong))

(defn amount-of-product
  "Reads how much of a product to buy.
   - written: the text"
  [written]
  (or-wrong (quantity/parse written)))

(defn day
  "Reads a day.
   - written: the text"
  [written]
  (or-wrong (calendar/parse-day written)))

(defn month
  "Reads a month.
   - written: the text"
  [written]
  (or-wrong (calendar/parse-month written)))

(defn optional-month
  "Reads a month of a field that may stay empty, which gives nil.
   - written: the text"
  [written]
  (when-not (= "" written)
    (month written)))

(defn one-of
  "Returns the reader of a closed set of options.
   - value->code: the code of each option"
  [value->code]
  (let [code->value (into {} (map (juxt val key)) value->code)]
    #(get code->value % wrong)))

(defn present?
  "Whether the form had a field at all.
   - typed: the form
   - field: the field"
  [typed field]
  (contains? typed (code-of field)))

(defn refuse
  "Returns what reading gives when some fields are wrong.
   - fields: the fields"
  [& fields]
  {:wrong (into #{} (map code-of) fields)})

(defn values
  "Reads every field at once. Returns a map of `:value`, with the same keys, or
   of `:wrong`, the codes of every field that is not right.
   - typed: the form
   - field->reader: the reader of each field"
  [typed field->reader]
  (let [found  (into {}
                     (map (fn [[field reader]]
                            (let [written (get typed (code-of field) "")]
                              [field (reader (str/trim written))])))
                     field->reader)
        errors (keep (fn [[field value]]
                       (when (= wrong value)
                         field))
                     found)]
    (if (seq errors)
      (apply refuse errors)
      {:value found})))
