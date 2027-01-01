(ns fintrack.testing.contract
  "The answers of the services that the contract keeps, one file for each group.
   The files are read while the tests compile, so a browser has them too."
  #?(:clj  (:require
            [clojure.data.json :as json]
            [clojure.java.io :as io])
     :cljs (:require-macros [fintrack.testing.contract])))

(defn read-json
  "Reads a JSON as the codecs receive it: with texts as keys.
   - text: the JSON"
  [text]
  #?(:clj  (json/read-str text)
     :cljs (js->clj (js/JSON.parse text))))

(defn write-json
  "Writes what a codec gives.
   - value: the value"
  [value]
  #?(:clj  (json/write-str value)
     :cljs (js/JSON.stringify (clj->js value))))

#?(:clj
   (defmacro file
     "Returns the text of a file of the contract.
      - group: the name of the file, without its extension"
     [group]
     (slurp (io/file "contract" (str group ".json")))))
