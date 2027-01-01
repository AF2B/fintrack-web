(ns fintrack.style-test
  "Every class of the style sheets is for something that the site draws. The
   other way round is checked each time that a test draws the site."
  (:require
   [clojure.java.io :as io]
   [clojure.set :as set]
   [clojure.string :as str]
   [clojure.test :refer [deftest is]]
   [fintrack.testing.style :as style]))

(def ^:private code
  (->> (file-seq (io/file "src/fintrack"))
       (filter #(str/ends-with? (str %) ".cljc"))
       (map slurp)
       str/join))

(def ^:private element-pattern
  #":[a-z][a-z0-9]*(?:\.[a-z][a-z0-9-]*)+")

(defn- mentioned
  "Every text, and every element with classes, that the code has."
  []
  (let [texts    (mapcat #(str/split (second %) #" ")
                         (re-seq #"\"([a-z][a-z0-9 -]*)\"" code))
        elements (mapcat #(rest (str/split % #"\."))
                         (re-seq element-pattern code))]
    (set (concat texts elements))))

(deftest every-class-is-used
  (is (empty? (set/difference (style/read-classes) (mentioned)))))
