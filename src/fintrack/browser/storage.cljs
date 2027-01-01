(ns fintrack.browser.storage
  "What this browser keeps between visits. It may forbid that, or have no room:
   nothing here fails because of it.")

(defn kept
  "Returns a JSON, or nil when there is none.
   - place: where it is"
  [place]
  (try
    (js->clj (js/JSON.parse (js/localStorage.getItem place)))
    (catch :default _
      ;; Nothing can be done about it, and the services have the truth.
      nil)))

(defn save!
  "Keeps a JSON. Returns whether the browser accepted it.
   - place: where
   - json: the value"
  [place json]
  (try
    (js/localStorage.setItem place (js/JSON.stringify (clj->js json)))
    true
    (catch :default _
      false)))

(defn remove!
  "Forgets a value.
   - place: where it is"
  [place]
  (try
    (js/localStorage.removeItem place)
    (catch :default _
      ;; A browser that forbids it has nothing to forget.
      nil)))
