(ns fintrack.server.journal
  "What a person did to the entries, and how a month was on another day."
  (:require
   [fintrack.codec :as codec]
   [fintrack.http :as http]
   [fintrack.server.entries :as entries]))

(def ^:private difference
  "An entry on both sides of a change. It has nothing where it did not exist."
  (codec/object {:id     codec/text
                 :before (codec/optional entries/entry)
                 :after  (codec/optional entries/entry)}))

(def ^:private action
  "Everything that a person changed at once. It `:can-undo` while no later
   action touched the same entries, and has some of them."
  (codec/object {:id       codec/text
                 :at       codec/moment
                 :created  codec/whole
                 :changed  codec/whole
                 :removed  codec/whole
                 :can-undo codec/flag
                 :entries  (codec/many difference)}))

(def journal
  "The actions, the newest first. The older ones start at `:next`."
  (codec/object {:known-since codec/day
                 :actions     (codec/many action)
                 :next        (codec/optional codec/whole)}))

(def comparison
  "A month at the end of a day, and at the end of another one or now."
  (codec/object {:known-since codec/day
                 :before      entries/sheet
                 :after       entries/summary
                 :differences (codec/many difference)}))

(defn reading
  "Reads the actions.
   - place: where to start, or nil for the newest"
  [place]
  (http/reading (http/with-query "/transactions/journal" [["before" place]])
                journal))

(defn comparing
  "Reads how a month was.
   - instants: a map of `:month`, `:on` and `:until`, which is nil for now"
  [instants]
  (let [{:keys [month on until]} instants]
    (http/reading (http/with-query "/transactions/journal/month"
                    [["month" month]
                     ["on" on]
                     ["until" until]])
                  comparison)))

(defn undoing
  "Puts the entries of an action back as they were before it.
   - id: the action"
  [id]
  (http/sending :post (str "/transactions/journal/" id "/undo")))
