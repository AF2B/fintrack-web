(ns fintrack.page.journal.differences
  "What is different in an entry, in words."
  (:require
   [clojure.string :as str]
   [fintrack.ui.field :as field]
   [fintrack.ui.names :as names]
   [fintrack.value.calendar :as calendar]))

(defn- described
  [{:keys [description date]
    :as   entry}]
  (str description
       ", "
       (calendar/display-day date)
       ", "
       (names/amount entry)))

(defn- readers
  "How each field is written. A change of the direction shows in the sign of the
   amount."
  [{:keys [categories accounts]}]
  [[:description :description]
   [:amount-cents names/amount]
   [:date (comp calendar/display-day :date)]
   [:category #(names/category categories (:category %))]
   [:account #(if-let [account (:account %)]
                (names/account accounts account)
                "Sem conta")]
   [:note :note]])

(defn- shown
  [value]
  (if (= "" value) "vazio" value))

(defn- turned
  [before
   after
   [property written]]
  (let [earlier (written before)
        later   (written after)]
    (when (not= earlier later)
      (str (str/lower-case (field/label-of property))
           " de "
           (shown earlier)
           " para "
           (shown later)))))

(defn sentence
  "Says what happened to an entry.
   - known: the `:categories` and the `:accounts`, which give names to codes
   - difference: the entry `:before` and `:after`"
  [known difference]
  (let [{:keys [before after]} difference]
    (cond
      (and before after)
      (str (described before)
           ": "
           (str/join "; " (keep #(turned before after %) (readers known))))

      after
      (str (described after) ": criado")

      before
      (str (described before) ": excluído"))))
