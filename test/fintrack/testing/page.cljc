(ns fintrack.testing.page
  "Reads what the site draws as a person does: by the role of each thing on the
   screen and by its name. Drawing something that a browser would not accept is
   an error."
  (:require
   [clojure.string :as str]))

(def ^:private cells #{"th" "td"})

(def ^:private controls #{"input" "select" "textarea"})

(defn normalized
  "Returns a text with one space between the words, as a person sees it.
   - text: the text"
  [text]
  (str/trim (str/replace text #"[\s\u00a0]+" " ")))

;; From what the functions of the pages return to elements.

(defn- flat
  "A list of children is the same as its children."
  [children]
  (mapcat #(if (seq? %) (flat %) [%]) children))

(defn- tag-and-classes
  [tag]
  (let [[named id]     (str/split (name tag) #"#")
        [element & classes] (str/split named #"\.")]
    {:tag     element
     :id      id
     :classes (vec classes)}))

(defn- child
  "An element reads its children as it was read itself, by `read-element`."
  [read-element
   path
   scope]
  (fn [position content]
    (cond
      (or (string? content) (number? content))
      (str content)

      (and (vector? content) (keyword? (first content)))
      (read-element (conj path position) scope content)

      :else
      (throw (ex-info "Not something to draw" {:content content})))))

(defn- refuse-repeated-keys
  [children]
  (let [drawing-keys (keep :drawing-key (filter map? children))]
    (when (and (seq drawing-keys) (not (apply distinct? drawing-keys)))
      (throw (ex-info "Two parts with the same key" {:keys drawing-keys})))))

(defn element
  "Reads what a function of the site drew.
   - path: where it is: the position of each element around it
   - scope: the keys of the elements around it
   - drawn: the element"
  [path
   scope
   drawn]
  (let [[tag & others]   drawn
        attributes       (when (map? (first others))
                           (first others))
        drawing-key      (:replicant/key attributes)
        inner            (cond-> scope
                           (some? drawing-key) (conj drawing-key))
        content          (remove nil? (flat (if attributes
                                              (rest others)
                                              others)))
        children         (vec (map-indexed (child element path inner) content))
        {:keys [id]
         :as   described} (tag-and-classes tag)]
    (refuse-repeated-keys children)
    (assoc described
           :attributes  (cond-> (or attributes {})
                          id (assoc :id id))
           :children    children
           :drawing-key drawing-key
           :path        path
           :scope       inner)))

(defn elements
  "Returns an element and everything inside it, in the order of the page.
   - node: the element"
  [node]
  (tree-seq map? #(filter map? (:children %)) node))

(defn classes
  "Returns the classes of an element.
   - node: the element"
  [node]
  (let [given (get-in node [:attributes :class])]
    (into (set (:classes node))
          (remove str/blank?)
          (mapcat #(str/split (name %) #" ")
                  (if (or (nil? given) (sequential? given)) given [given])))))

(defn- raw-text
  [node]
  (if (string? node)
    node
    (str/join (map raw-text (:children node)))))

(defn contents
  "Returns what a person reads in an element. The cells of a line have nothing
   between them, as a person has.
   - node: the element"
  [node]
  (normalized (if (= "tr" (:tag node))
                (str/join " "
                          (map raw-text
                               (filter #(cells (:tag %)) (:children node))))
                (raw-text node))))

(defn around
  "Returns the elements around one, from the closest.
   - page: the whole page
   - node: the element"
  [page node]
  (let [{:keys [path]} node]
    (reverse (filter #(and (< (count (:path %)) (count path))
                           (= (:path %) (subvec path 0 (count (:path %)))))
                     (elements page)))))

(defn closest
  "Returns the closest element with a tag, which may be the element itself.
   - page: the whole page
   - node: the element
   - tag: the tag"
  [page
   node
   tag]
  (first (filter #(= tag (:tag %)) (cons node (around page node)))))

;; What a person calls things.

(defn- heading?
  [{:keys [tag]}]
  (boolean (re-matches #"h[1-6]" tag)))

(defn checkbox?
  "Whether an element is one that a person marks.
   - node: the element"
  [node]
  (= "checkbox" (get-in node [:attributes :type])))

(defn- labelled?
  [{:keys [attributes]}]
  (some? (:aria-label attributes)))

(def ^:private role->match
  {:alert      #(= "alert" (get-in % [:attributes :role]))
   :article    #(= "article" (:tag %))
   :button     #(= "button" (:tag %))
   :checkbox   checkbox?
   :dialog     #(= "dialog" (:tag %))
   :field      #(contains? controls (:tag %))
   :heading    heading?
   :link       #(and (= "a" (:tag %)) (some? (get-in % [:attributes :href])))
   :navigation #(= "nav" (:tag %))
   :option     #(= "option" (:tag %))
   :region     #(and (= "section" (:tag %)) (labelled? %))
   :row        #(= "tr" (:tag %))
   :text       #(some string? (:children %))})

(defn- label-of
  [page {:keys [attributes]
         :as   node}]
  (let [{:keys [id]} attributes
        points-here? #(and (= "label" (:tag %))
                           (= id (get-in % [:attributes :for])))
        pointing     (when id
                       (first (filter points-here? (elements page))))]
    (or pointing (closest page node "label"))))

(defn- name-of
  [page
   role
   node]
  (cond
    (and (labelled? node) (not (#{:text :row :alert} role)))
    (normalized (get-in node [:attributes :aria-label]))

    (contains? controls (:tag node))
    (if-let [label (label-of page node)]
      (contents label)
      "")

    (#{:dialog :region :article :navigation} role)
    ""

    :else
    (contents node)))

(defn- step
  "The elements of a role with a name inside others: the exact one or, without
   it, the ones that have it inside."
  [page
   places
   [role called]]
  (let [matches? (role->match role)
        all      (into []
                       (comp (mapcat (comp rest elements))
                             (filter matches?)
                             (distinct)
                             (map (fn [node]
                                    [node (name-of page role node)])))
                       places)
        exact    (filter #(= (normalized called) (second %)) all)]
    (map first
         (if (seq exact)
           exact
           (filter #(str/includes? (second %) (normalized called)) all)))))

(defn matching
  "Returns everything on the page that is in a place.
   - page: the whole page
   - place: a role and a name for each step, from the outside"
  [page place]
  (reduce #(step page %1 %2) [page] place))

(defn names
  "Returns what everything in a place is called, in the order of the page.
   - page: the whole page
   - place: the place"
  [page place]
  (let [[role] (peek place)]
    (mapv #(name-of page role %) (matching page place))))

;; What a control has, before a person touches it.

(defn- chosen-by-default
  [node]
  (let [options (filter #(= "option" (:tag %)) (elements node))
        marked  (fn [attribute]
                  (first (filter #(get-in % [:attributes attribute]) options)))]
    (or (marked :selected)
        (marked :default-selected)
        (first options))))

(defn option-value
  "Returns what an option stands for.
   - option: the element"
  [option]
  (get-in option [:attributes :value] (contents option)))

(defn drawn-value
  "Returns the value that the site gave to a control.
   - node: the control"
  [node]
  (let [{:keys [tag attributes]} node]
    (cond
      (checkbox? node)
      (boolean (get attributes :checked (:default-checked attributes)))

      (= "select" tag)
      (if-let [option (chosen-by-default node)]
        (option-value option)
        "")

      :else
      (str (get attributes :value (:default-value attributes))))))
