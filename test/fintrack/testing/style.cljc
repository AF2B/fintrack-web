(ns fintrack.testing.style
  "The classes of the style sheets. They are read while the tests compile, so a
   browser has them too."
  #?(:clj  (:require
            [clojure.java.io :as io]
            [clojure.string :as str])
     :cljs (:require-macros [fintrack.testing.style])))

#?(:clj
   (defn- rules
     "The text of every style sheet, without comments and imports."
     []
     (->> (file-seq (io/file "src/styles"))
          (filter #(str/ends-with? (str %) ".css"))
          (map #(str/replace (slurp %) #"(?s)/\*.*?\*/|@import[^;]*;" ""))
          str/join)))

#?(:clj
   (defmacro read-classes
     "Returns every class that a style sheet has."
     []
     (into #{} (map second) (re-seq #"\.([a-z][a-z0-9-]*)" (rules)))))
