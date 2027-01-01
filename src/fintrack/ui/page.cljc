(ns fintrack.ui.page
  "The frame of what a page shows: its title, its panels, and values on their
   way."
  (:require
   [fintrack.ui.button :as button]
   [fintrack.ui.words :as words]))

(defn heading
  "Draws the name of the page.
   - label: the name
   - actions: what a person does with the whole page"
  [label & actions]
  [:div.page-title
   [:h1.page-title-name label]
   (when (some some? actions)
     (into [:div.page-title-actions] actions))])

(defn panel
  "Draws a titled part of a page. It takes the focus when the line that a person
   was on is removed.
   - options: its `:title`, the `:actions` beside it and an `:id`, when
     something else points to it
   - content: what is inside it"
  [options & content]
  (let [{:keys [title actions id]} options]
    (into [:section.panel
           {:aria-label title
            :tabindex   "-1"
            :id         id}
           [:div.panel-header
            [:h2.panel-title title]
            (when (some some? actions)
              (into [:div.panel-actions] actions))]]
          content)))

(defn nothing
  "Draws what a list shows when it has nothing.
   - text: what it says"
  [text]
  [:p.table-empty text])

(defn detail
  "Draws the second line of a cell.
   - content: what is inside it"
  [& content]
  (into [:span.table-detail] content))

(defn joined
  "Draws several parts where only one is accepted. It has no box of its own.
   - content: the parts"
  [& content]
  (into [:div.joined] content))

(defn- refused-line
  [{:keys [source line column]}]
  [:li
   (words/listed source
                 (when (pos? line)
                   (str "linha " line))
                 column)])

(defn- note
  [{:keys [lines request-id]
    :as   cause}
   action]
  [:div.failure-note {:role "alert"}
   [:p (words/explain cause)]
   (when (seq lines)
     [:p "Corrija e envie de novo:"])
   (when (seq lines)
     (into [:ul.failure-note-lines] (map refused-line) lines))
   (when request-id
     [:p.failure-note-request (str "Código do atendimento: " request-id)])
   action])

(defn failure
  "Says what went wrong, when something did.
   - cause: the failure, or nil"
  [cause]
  (when cause
    (note cause nil)))

(defn failure-with-retry
  "Says what went wrong with the values of the screen.
   - cause: the failure"
  [cause]
  (note cause (button/secondary words/retry [:query/retry])))

(defn loaded
  "Draws a value of the services in every situation of the request.
   - remote: the value in its situation
   - draw: a function of the value, once it is here"
  [remote draw]
  ;; No default: an unknown phase is a defect and must fail.
  (case (:phase remote)
    :loading [:output words/loading]
    :failed  (failure-with-retry (:failure remote))
    :loaded  (draw (:value remote))))

(defn option
  "Draws an option of a list.
   - chosen: the value of the chosen one
   - choice: its `:value` and its `:label`"
  [chosen choice]
  (let [{:keys [value label]} choice]
    [:option
     {:value    value
      :selected (= value chosen)}
     label]))

(defn picker
  "Draws a choice beside the title of a page.
   - options: its `:id`, its `:label`, the value that is `:chosen`, the
     `:choices`, each one with its `:value` and its `:label`, and the `:action`,
     which receives the value"
  [options]
  (let [{:keys [id label chosen choices action]} options]
    [:div.picker
     [:label {:for id} label]
     (into [:select
            {:id id
             :on {:change (conj action :event/value)}}]
           (map #(option chosen %))
           choices)]))
