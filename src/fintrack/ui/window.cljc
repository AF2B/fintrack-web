(ns fintrack.ui.window
  "How the windows over the page look: a form, a question, a notice or a field
   that receives files. The browser moves the focus inside when one opens, and
   back to what opened it when it closes.

   The kinds of window are described by maps. Every function of one receives the
   state and the window:

   - `:title`, a text or a function;
   - `:wide?`, when it fits a table;
   - `:needs`, the queries of what it shows;
   - `:body`, which draws what is inside.

   A form has, in the place of the body:

   - `:notes`, what a person should know before typing;
   - `:fields`, which also receives the codes of the refused fields;
   - `:confirm`, the button that sends it;
   - `:submit`, which also receives what was typed, and returns the state;
   - `:extras`, other buttons, each one with its `:label` and an `:action` that
     receives what was typed."
  (:require
   [fintrack.state.effect :as effect]
   [fintrack.state.task :as task]
   [fintrack.state.window :as window]
   [fintrack.ui.button :as button]
   [fintrack.ui.page :as page]
   [fintrack.ui.words :as words]))

(defn submit-checked
  "Goes on with a form when nothing is wrong with what was typed. Otherwise, it
   marks the wrong fields.
   - state: the state
   - window: the window
   - checked: what was read: a `:value`, or the codes of the `:wrong` fields
   - continue: a function of the state and of the value"
  [state
   window
   checked
   continue]
  (let [{:keys [value wrong]} checked
        marked                (window/change state
                                             (:id window)
                                             assoc
                                             :invalid
                                             (or wrong #{}))]
    (if wrong
      marked
      (continue marked value))))

(defn- buttons
  [{:keys [id]}
   confirm
   running?]
  (list (button/secondary words/cancel [:window/close id])
        (button/submit (if running? words/saving confirm) running?)))

(defn- form
  [state
   {:keys [id invalid]
    :as   window}
   {:keys [notes fields confirm extras]}]
  (let [task-id  (window/task-of window)
        cause    (task/failure state task-id)
        running? (task/running? state task-id)]
    (page/joined
     (when notes
       (map (fn [text]
              [:p.explanation text])
            (notes state window)))
     [:form.form
      {:on {:submit [:window/submit id :event/form]}}
      [:div.form-fields
       (fields state window (into (set invalid) (:fields cause)))]
      (page/failure cause)
      [:div.buttons {:replicant/key :buttons}
       (when extras
         (map (fn [{:keys [label action]}]
                (button/secondary label (conj action :event/form)))
              (extras state window)))
       (buttons window (or confirm words/save) running?)]])))

(defn- question
  [state {:keys [id text confirm]
          :as   window}]
  (let [task-id (window/task-of window)]
    (page/joined
     [:p.dialog-question text]
     (page/failure (task/failure state task-id))
     [:div.buttons.buttons-apart {:replicant/key :buttons}
      (button/secondary words/cancel [:window/close id])
      (button/view {:kind      :danger
                    :label     confirm
                    :action    [:window/confirm id]
                    :disabled? (task/running? state task-id)})])))

(defn- notice
  [_ {:keys [id text]}]
  (page/joined
   [:p text]
   [:div.buttons {:replicant/key :buttons}
    (button/secondary words/close [:window/close id])]))

(defn files-field
  "Draws a field that receives files, with the button that sends them. The
   window keeps the ones that were `:chosen`.
   - state: the state
   - window: the window
   - options: the kinds of file that it accepts, `:accept`, whether it is
     `:multiple?`, the button that sends them, `:confirm`, and its `:action`"
  [state
   window
   options]
  (let [{:keys [accept multiple? confirm action]} options
        {:keys [id chosen]}                       window
        task-id                                   (window/task-of window)
        running?                                  (task/running? state task-id)]
    (page/joined
     [:label.upload-label {:for "upload"} "Arquivo"]
     [:input.upload-input
      {:id       "upload"
       :type     "file"
       :accept   accept
       :multiple (boolean multiple?)
       ;; The same file, now corrected, only counts as a change after an empty
       ;; field.
       :on       {:click  [:window/empty-files id]
                  :change [:window/choose-files id :event/files]}}]
     (page/failure (task/failure state task-id))
     [:div.buttons.buttons-apart {:replicant/key :buttons}
      (button/secondary words/cancel [:window/close id])
      (button/view {:kind      :primary
                    :label     (if running? "Enviando…" confirm)
                    :action    action
                    :disabled? (or running? (empty? chosen))})])))

(defn- upload
  [state {:keys [id note accept multiple? confirm]
          :as   window}]
  (page/joined
   [:p.upload-note note]
   (files-field state
                window
                {:accept    accept
                 :multiple? multiple?
                 :confirm   (or confirm "Enviar")
                 :action    [:window/send-files id]})))

(def shared
  "The kinds of window that need nothing from a page:

   - a `:question` before something that a person may regret, with its `:title`,
     the `:text` of what is about to happen, the button that goes ahead,
     `:confirm`, and the `:request`. It may have the action `:then`, which runs
     when it happened. Without a request, the action is all that happens;
   - a `:notice`, with its `:title` and its `:text`;
   - an `:upload`, with its `:title`, a `:note` about the data that is already
     there, the kinds of file that it accepts, and `:sending`, the action that
     receives the window and the files."
  {:question {:title :title
              :body  question}
   :notice   {:title :title
              :body  notice}
   :upload   {:title :title
              :body  upload}})

(defn view
  "Draws a window.
   - state: the state
   - kinds: the description of each kind of window
   - window: the window"
  [state
   kinds
   window]
  (let [{:keys [id kind]}                window
        {:keys [wide? body]
         :as   description} (kinds kind)
        label                            (:title description)
        label                            (if (ifn? label)
                                           (if (keyword? label)
                                             (label window)
                                             (label state window))
                                           label)]
    [:dialog.dialog
     {:replicant/key        id
      :replicant/on-mount   [:dialog/opened]
      :replicant/on-unmount [:dialog/closed]
      :class                (if wide? "dialog-wide" "dialog-usual")
      :aria-label           label
      ;; It takes the focus of a line that leaves.
      :tabindex             "-1"
      :on                   {:cancel [:window/close id]
                             :close  [:window/close id]}}
     [:h2.dialog-title label]
     (if body
       (body state window)
       (form state window description))]))

(defn- confirm
  [state id]
  (let [{:keys [request then]
         :as   window} (window/by-id state id)]
    (if request
      (task/run state
                (window/task-of window)
                {:request  request
                 :changes? true
                 :done     [:window/confirmed id then]})
      (effect/dispatch state [:window/confirmed id then nil]))))

(defn- confirmed
  [state
   id
   then
   _]
  (cond-> (window/close state id)
    then (effect/dispatch then)))

(defn- choose-files
  [state
   id
   files]
  (-> state
      (task/clear (window/task-of {:id id}))
      (window/change id assoc :chosen files)))

(defn- send-files
  [state id]
  (let [{:keys [sending chosen]} (window/by-id state id)]
    (effect/dispatch state (conj sending id chosen))))

(defn handlers
  "Returns what the windows do for each action.
   - kinds: the description of each kind of window"
  [kinds]
  (merge window/handlers
         {:window/confirm      confirm
          :window/confirmed    confirmed
          :window/choose-files choose-files
          :window/empty-files  (fn [state id]
                                 (window/change state id assoc :chosen []))
          :window/send-files   send-files
          :window/submit       (fn [state id typed]
                                 (let [window (window/by-id state id)
                                       submit (:submit (kinds (:kind window)))]
                                   (submit state window typed)))}))
