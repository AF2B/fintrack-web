(ns fintrack.browser.event
  "What an action takes from an event of the browser. An action names it, such
   as in `[:home/search :event/value]`."
  (:require
   [clojure.string :as str]))

(def ^:private full-percent 100)

(def ^:private main-button 0)

(defn- percent
  "How far the pointer is from the left side of the element, in percent of its
   width."
  [^js/PointerEvent event]
  (let [box   (.getBoundingClientRect (.-currentTarget event))
        width (.-width box)]
    (if (zero? width)
      0
      (* full-percent (/ (- (.-clientX event) (.-left box)) width)))))

(defn- typed
  "What the form around an element has. Files are left out: they are not text."
  [^js/Element element]
  (into {}
        (keep (fn [[field value]]
                (when (string? value)
                  [field value])))
        (es6-iterator-seq (.entries (js/FormData. (.closest element "form"))))))

(defn- value-of
  [placeholder ^js/Event event]
  (let [^js target (.-target event)]
    (case placeholder
      :event/value   (.-value target)
      :event/checked (.-checked target)
      :event/files   (vec (array-seq (.-files target)))
      :event/form    (typed (.-currentTarget event))
      :event/percent (percent event))))

(defn- placeholder?
  [part]
  (and (keyword? part) (= "event" (namespace part))))

(defn completed
  "Returns the action with what the event has in the place of its names.
   - action: the action
   - event: the event"
  [action event]
  (mapv #(if (placeholder? %) (value-of % event) %) action))

(defn plain-click?
  "Whether a person only clicked. With a key or with another button, the click
   opens a link somewhere else, and that is left to the browser.
   - event: the event"
  [^js/MouseEvent event]
  (and (= main-button (.-button event))
       (not (or (.-ctrlKey event)
                (.-metaKey event)
                (.-shiftKey event)
                (.-altKey event)))))

(defn about-itself?
  "Whether an event is about the element that listens to it, and not about one
   inside it. A file field also sends `cancel` when nothing is chosen.
   - event: the event"
  [^js/Event event]
  (identical? (.-target event) (.-currentTarget event)))

(defn file-field?
  "Whether an element chooses files.
   - element: the element"
  [^js/HTMLInputElement element]
  (and (= "INPUT" (.-tagName element))
       (= "file" (str/lower-case (.-type element)))))
