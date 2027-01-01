(ns fintrack.server.categories
  "Categories of the entries."
  (:require
   [clojure.string :as str]
   [fintrack.codec :as codec]
   [fintrack.http :as http]
   [fintrack.server.entries :as entries]))

(def ^:private custom-prefix "custom-")

(def ^:private input-properties
  {:label codec/text
   :icon  codec/text})

(def categories
  "What an entry may be about. A removed one still names its old entries. An
   `:income` one is what usually comes in, such as a salary."
  (codec/many (codec/object (assoc input-properties
                                   :id codec/text
                                   :removed codec/flag
                                   :income (codec/or-else codec/flag false)))))

(def suggestion
  "What an entry probably is. Empty when nobody can tell."
  (codec/object {:category  (codec/optional codec/text)
                 :direction (codec/optional entries/direction)}))

(defn custom?
  "Whether a person created the category. The ones of the system stay.
   - category: the category"
  [category]
  (str/starts-with? (:id category) custom-prefix))

(def reading
  "Reads the categories."
  (http/reading "/categories" categories))

(defn creating
  "Creates a category.
   - category: its `:label` and its `:icon`"
  [category]
  (http/with-body (http/sending :post "/categories")
    (codec/object input-properties)
    category))

(defn removing
  "Removes a category.
   - id: the category"
  [id]
  (http/sending :delete (str "/categories/" id)))

(defn suggesting
  "Asks what an entry probably is.
   - description: the description of the entry"
  [description]
  (http/reading (http/with-query "/categories/suggestion"
                  [["description" description]])
                suggestion))
