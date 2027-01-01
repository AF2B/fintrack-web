(ns fintrack.page.goals
  "What a person is saving for, and how much each category may take from a
   month."
  (:require
   [fintrack.page.goals.budgets :as budget-list]
   [fintrack.page.goals.contributions :as contributions]
   [fintrack.page.goals.goal-list :as goal-list]
   [fintrack.server.budgets :as budgets]
   [fintrack.server.goals :as goals]
   [fintrack.state.months :as months]
   [fintrack.state.query :as query]
   [fintrack.state.task :as task]
   [fintrack.state.window :as window]
   [fintrack.ui.button :as button]
   [fintrack.ui.download :as download]
   [fintrack.ui.files :as files]
   [fintrack.ui.months :as month-choice]
   [fintrack.ui.page :as page]
   [fintrack.ui.words :as words]))

(def ^:private copying
  "The task that repeats the limits of the month before."
  [:goals :copying])

(def ^:private importing
  {:kind    :upload
   :title   "Importar metas e envelopes"
   :note    (str "Excel (.xlsx, .xls) ou CSV: metas precisam de nome e valor "
                 "alvo; envelopes, de categoria, mês e limite. Uma meta com o "
                 "mesmo nome e um envelope do mesmo mês e categoria são "
                 "substituídos. O resto continua.")
   :accept  files/sheet
   :sending [:goals/import]})

(defn- needs
  [state]
  (let [{:keys [month]} (months/known state)]
    (cond-> [[:goals] [:months]]
      month (into [[:budgets month] [:usual month]]))))

(defn- goals-panel
  [state]
  (page/panel {:title   "Metas financeiras"
               :actions [(button/secondary "Nova meta"
                                           [:window/open
                                            (goal-list/changing nil)])]}
              (page/loaded (query/remote state [:goals]) goal-list/view)))

(defn- budgets-panel
  [state {:keys [month]
          :as   shown}]
  (page/panel
   {:title   "Envelopes do mês"
    :actions [(month-choice/picker shown)
              (button/view {:kind      :secondary
                            :label     "Copiar limites anteriores"
                            :disabled? (task/running? state copying)
                            :action    [:task/run
                                        copying
                                        {:request  (budgets/copying month)
                                         :changes? true}]})]}
   (page/failure (task/failure state copying))
   (page/loaded (query/remote state [:budgets month])
                #(budget-list/view month %))))

(defn- view
  [state]
  (list
   (page/heading "Metas"
                 (button/secondary words/import-sheet
                                   [:window/open importing])
                 (download/view state {:label words/export-sheet
                                       :path  goals/file-path
                                       :name  "metas.xlsx"}))
   (goals-panel state)
   (page/loaded (months/shown state) #(budgets-panel state %))))

(defn- import-file
  [state
   id
   [file]]
  (window/submit state {:id id} (goals/importing file)))

(def page
  "The description of the page."
  {:needs  needs
   ;; What failed was about the other month.
   :follow #(months/follow % (fn [state] (task/clear state copying)))
   :view   view})

(def windows
  "The windows of the page."
  (merge budget-list/windows
         contributions/windows
         goal-list/windows))

(def handlers
  "What the page does for each action."
  {:goals/import import-file})
