(ns fintrack.value.share
  "Parts of a whole, in basis points: 10,000 of them are the whole. One may go
   far beyond it: who spent a hundred times the limit has 1,000,000."
  (:require
   [fintrack.value.decimal :as decimal]))

(def ^:private whole 10000)

(def ^:private points-per-percent 100)

(def ^:private full-percent 100)

(def ^:private points-per-tenth
  "A tenth of a percent is the smallest part that a person sees."
  10)

(def ^:private tenth-places 1)

(defn of-largest
  "Returns the size of an amount beside the largest one of a drawing.
   - largest: the largest amount
   - amount: the amount"
  [largest amount]
  (if (zero? largest)
    0
    (quot (+ (* amount whole) (quot largest 2)) largest)))

(defn percent
  "Returns the length of a bar. A share beyond the whole fills it.
   - share: the share"
  [share]
  (min full-percent (double (/ share points-per-percent))))

(defn- tenths
  [share]
  (quot (+ (abs share) (quot points-per-tenth 2)) points-per-tenth))

(defn- written
  [share positive-sign]
  (let [amount (tenths share)]
    (str (cond
           (zero? amount) ""
           (neg? share)   "-"
           :else          positive-sign)
         (decimal/short-form amount tenth-places)
         "%")))

(defn display
  "Writes a share, such as `12,5%`.
   - share: the share"
  [share]
  (written share ""))

(defn display-change
  "Writes a change with its sign, such as `+12,5%`.
   - share: the change"
  [share]
  (written share "+"))
