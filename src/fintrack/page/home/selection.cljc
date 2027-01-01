(ns fintrack.page.home.selection
  "What a person can do to every marked entry, and what undoes a deletion.

   The page has the chosen `:destination` of the marked ones, and the ones that
   were `:moving` when something failed: the failure is only about them."
  (:require
   [fintrack.page.home.entries :as entry-list]
   [fintrack.server.entries :as entries]
   [fintrack.state.months :as months]
   [fintrack.state.task :as task]
   [fintrack.ui.button :as button]
   [fintrack.ui.field :as field]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]))

(def ^:private moving [:home :moving])

(def ^:private undoing [:home :undoing])

(defn- category-destinations
  [categories]
  (map (fn [{:keys [id]}]
         {:value    (str "category:" id)
          :label    (names/category categories id)
          :category id})
       (names/selectable nil categories)))

(defn- account-destinations
  "Who has no account does not see them."
  [accounts]
  (let [known (names/selectable nil accounts)]
    (when (seq known)
      (cons {:value   "account:"
             :label   "Sem conta"
             :account nil}
            (map (fn [{:keys [id]
                       :as   account}]
                   {:value   (str "account:" id)
                    :label   (:name account)
                    :account id})
                 known)))))

(defn- moving-to
  [{:keys [category account]} ids]
  (if category
    (entries/recategorizing category ids)
    (entries/assigning account ids)))

(defn- group
  [field
   chosen
   options]
  (when (seq options)
    (into [:optgroup {:label (field/label-of field)}]
          (map #(page/option chosen %))
          options)))

(defn bar
  "Draws what can be done to the marked entries.
   - state: the state
   - marked: the marked ones that are on the screen: a filter hides the others
   - options: the `:categories` and the `:accounts`"
  [state
   marked
   options]
  (let [{:keys [categories accounts]} options
        by-category                   (category-destinations categories)
        by-account                    (account-destinations accounts)
        chosen                        (get-in state [:page :destination] "")
        destination                   (first (filter #(= chosen (:value %))
                                                     (concat by-category
                                                             by-account)))
        ids                           (mapv :id marked)
        howmany                       (count ids)
        running?                      (task/running? state moving)]
    [:div.selection
     [:div.selection-row
      [:output.selection-count
       (str howmany (if (= 1 howmany) " marcado" " marcados"))]
      [:select.compact-select
       {:aria-label "Trocar para…"
        :on         {:change [:home/choose-destination :event/value]}}
       (page/option chosen {:value ""
                            :label "Trocar para…"})
       (group :category chosen by-category)
       (group :account chosen by-account)]
      (button/view {:kind      :secondary
                    :label     "Trocar"
                    :disabled? (or (nil? destination)
                                   (empty? ids)
                                   running?)
                    :action    [:home/move ids destination]})
      (when (seq marked)
        (button/view {:kind   :danger
                      :label  words/delete
                      :named  "Excluir os marcados"
                      :action [:window/open (entry-list/deleting marked)]}))
      (button/quiet "Desmarcar" nil [:home/mark #{}])]
     (when (= ids (get-in state [:page :moving]))
       (page/failure (task/failure state moving)))]))

(defn note
  "Says what was just deleted, and takes it back.
   - state: the state
   - deleted: the entries"
  [state deleted]
  [:div.undo
   [:div.undo-row
    [:output
     (if (= 1 (count deleted))
       (str "“" (:description (first deleted)) "” foi excluído.")
       (str (count deleted) " lançamentos excluídos."))]
    (button/view {:kind      :secondary
                  :label     words/undo
                  :disabled? (task/running? state undoing)
                  :action    [:home/undo]})]
   (page/failure (task/failure state undoing))])

(defn mark
  "Marks exactly these entries.
   - state: the state
   - ids: the entries"
  [state ids]
  (cond-> (assoc-in state [:page :marked] ids)
    (empty? ids) (update :page dissoc :destination :moving)))

(defn- move
  [state
   ids
   destination]
  (task/run (assoc-in state [:page :moving] ids)
            moving
            {:request  (moving-to destination ids)
             :changes? true
             :done     [:home/moved]}))

(defn- undo
  [state]
  (task/run state
            undoing
            {:request  (entries/restoring (mapv :id
                                                (get-in state
                                                        [:page :deleted])))
             :changes? true
             :done     [:home/undone]}))

(defn- undone
  [state _]
  (let [{:keys [date]} (first (get-in state [:page :deleted]))]
    (-> state
        (months/choose (calendar/month-of date))
        (update :page dissoc :deleted))))

(def handlers
  "What this part of the page does for each action."
  {:home/mark               mark
   :home/choose-destination (fn [state chosen]
                              (assoc-in state [:page :destination] chosen))
   :home/move               move
   :home/moved              (fn [state _]
                              (mark state #{}))
   :home/deleted            (fn [state deleted]
                              (-> state
                                  (mark #{})
                                  (task/clear undoing)
                                  (assoc-in [:page :deleted] deleted)))
   :home/undo               undo
   :home/undone             undone})
