(ns fintrack.codec
  "Pieces that describe the JSON of the services, which is Clojure data with
   texts as keys. Each description reads and writes, so the two directions
   cannot disagree."
  (:require
   [clojure.set :as set]
   [clojure.string :as str]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.decimal :as decimal]))

(def invalid
  "What reading gives for a JSON that is not the expected one."
  ::invalid)

(defn invalid?
  "Whether a value could not be read.
   - value: what `decode` returned"
  [value]
  (= invalid value))

(defn decode
  "Reads a JSON, or returns `invalid`.
   - codec: the description
   - json: the JSON"
  [codec json]
  ((:read codec) json))

(defn encode
  "Writes a value as a JSON.
   - codec: the description
   - value: the value"
  [codec value]
  ((:write codec) value))

(defn- checked
  [accepted?]
  {:read  #(if (accepted? %) % invalid)
   :write identity})

(def text
  "A text."
  (checked string?))

(def whole
  "A whole number, such as an amount of cents."
  (checked decimal/safe?))

(def flag
  "True or false."
  (checked boolean?))

(def day
  "A day that exists."
  (checked #(and (string? %) (calendar/day? %))))

(def month
  "A month of a year."
  (checked #(and (string? %) (calendar/month? %))))

(def moment
  "An instant."
  (checked #(and (string? %) (calendar/moment? %))))

(defn enumeration
  "Describes a closed set of values.
   - code->value: each code of the services, and its value"
  [code->value]
  (let [value->code (set/map-invert code->value)]
    {:read  #(get code->value % invalid)
     :write value->code}))

(defn many
  "Describes a list.
   - codec: the description of each item"
  [codec]
  {:read  (fn [json]
            (if (sequential? json)
              (let [values (mapv #(decode codec %) json)]
                (if (some invalid? values) invalid values))
              invalid))
   :write #(mapv (partial encode codec) %)})

(defn optional
  "Describes a property that may be missing, or null. The value then has no
   key for it.
   - codec: the description of its value"
  [codec]
  (assoc codec :optional? true))

(defn or-else
  "Describes a property that the services leave out when it has its usual
   value.
   - codec: the description of its value
   - usual: the usual value"
  [codec usual]
  (assoc codec
         :optional? true
         :usual usual))

(defn- property-of
  [property]
  (str/replace (name property) "-" "_"))

(defn- read-property
  [json
   entity
   property
   {:keys [optional? usual]
    :as   codec}]
  (let [found (get json (property-of property))
        value (when (some? found)
                (decode codec found))]
    (cond
      (and (nil? found) (not optional?)) (reduced invalid)
      (invalid? value)                   (reduced invalid)
      (some? value)                      (assoc entity property value)
      (some? usual)                      (assoc entity property usual)
      :else                              entity)))

(defn- write-property
  [entity
   json
   property
   {:keys [usual]
    :as   codec}]
  (let [value (get entity property)]
    (if (or (nil? value) (= usual value))
      json
      (assoc json (property-of property) (encode codec value)))))

(defn object
  "Describes an object. The name of each property is the one of its key:
   `:amount-cents` is `amount_cents`. Reading ignores the properties that are
   not here.
   - properties: each key, and the description of its value"
  [properties]
  {:read  (fn [json]
            (if (map? json)
              (reduce-kv #(read-property json %1 %2 %3) {} properties)
              invalid))
   :write (fn [entity]
            (reduce-kv #(write-property entity %1 %2 %3) {} properties))})
