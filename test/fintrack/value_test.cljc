(ns fintrack.value-test
  "Money, dates and shares: what is read, written and shown."
  (:require
   [clojure.string :as str]
   [clojure.test :refer [are deftest is testing]]
   [clojure.test.check.clojure-test :as check]
   [clojure.test.check.generators :as gen]
   [clojure.test.check.properties :as prop]
   [fintrack.ui.chart :as chart]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]
   [fintrack.value.quantity :as quantity]
   [fintrack.value.share :as share]))

(def ^:private runs 300)

(def ^:private most-cents
  "The services accept no amount above one billion."
  100000000000)

(def ^:private amounts
  "Digits as a person types them, and not as the program writes them."
  (gen/fmap (fn [[whole cents]]
              (str whole "," (when (< cents 10) "0") cents))
            (gen/tuple (gen/choose 0 999999999) (gen/choose 0 99))))

(def ^:private months
  (gen/fmap (fn [[year month]]
              (str year "-" (when (< month 10) "0") month))
            (gen/tuple (gen/choose 1000 9990) (gen/choose 1 12))))

(check/defspec an-amount-has-the-digits-that-were-typed runs
  (prop/for-all [typed amounts]
    (= (parse-long (str/replace typed "," ""))
       (cents/parse typed))))

(check/defspec what-is-written-is-read-back runs
  (prop/for-all [amount (gen/choose (- most-cents) most-cents)]
    (= amount (cents/parse-signed (cents/write amount)))))

(deftest what-a-person-usually-types
  (are [typed amount] (= amount (cents/parse typed))
    "1.234,56" 123456
    "1234,5"   123450
    "R$ 10"    1000
    "10.000"   1000000
    "0,07"     7))

(deftest what-is-not-an-amount
  (doseq [typed ["" "abc" "1,234" "1.23,4" "--1" "1e3" "0x10" "12.34.5"
                 "1,2,3" " "]]
    (is (nil? (cents/parse typed)) typed)))

(deftest an-amount-is-shown-with-its-sign
  (is (= "-R$\u00a01.234,50" (cents/display (cents/parse-signed "-1.234,5"))))
  (is (= "R$\u00a00,00" (cents/display (cents/parse-signed "")))))

(check/defspec months-go-back-and-forth runs
  (prop/for-all [month   months
                 howmany (gen/choose 0 120)]
    (= month
       (calendar/add-months (- howmany)
                            (calendar/add-months howmany month)))))

(deftest the-year-turns
  (is (= "2027-01" (calendar/add-months 1 "2026-12")))
  (is (= "2026-12-31" (calendar/day-before "2027-01-01")))
  (is (= "2028-02-29" (calendar/day-before "2028-03-01")))
  (is (= "2027-02-28" (calendar/day-before "2027-03-01"))))

(deftest which-days-exist
  (is (= "2028-02-29" (calendar/parse-day "2028-02-29")))
  (doseq [typed ["2027-02-29" "2026-04-31" "2026-00-10" "26-04-10" "2026-4-1"
                 ""]]
    (is (nil? (calendar/parse-day typed)) typed)))

(deftest days-and-months-for-a-person
  (is (= "06/04/2026" (calendar/display-day "2026-04-06")))
  (is (= "março de 2026" (calendar/display-month "2026-03"))))

(deftest a-share-never-divides-by-zero
  (is (zero? (share/percent (share/of-largest 0 0)))))

(deftest quantities-are-written-as-they-are-read
  (are [typed written] (= written (quantity/display (quantity/parse typed)))
    "2"     "2"
    "0,435" "0,435"
    "1.5"   "1,5"))

(deftest quantities-are-above-zero-and-have-a-limit
  (doseq [typed ["" "0" "0,0" "-1" "1e3" "0,00001" "100001" "1,2,3" "abc"]]
    (testing typed
      (is (nil? (quantity/parse typed))))))

(deftest the-closest-point
  (is (= 1 (chart/nearest 65 [0 40 100])))
  (is (= 2 (chart/nearest 90 [0 40 100])))
  (is (= 0 (chart/nearest 50 [0 100])))
  (is (nil? (chart/nearest 50 []))))
