(ns fintrack.page.home
  "The sheet of a month: its numbers, its entries, and everything that changes
   them."
  (:require
   [fintrack.page.home.allowance :as allowance]
   [fintrack.page.home.entries :as entry-list]
   [fintrack.page.home.entry-form :as entry-form]
   [fintrack.page.home.overview :as overview]
   [fintrack.page.home.receipt :as receipt]
   [fintrack.page.home.review :as review]
   [fintrack.page.home.search :as search]
   [fintrack.page.home.selection :as selection]
   [fintrack.page.home.waiting :as waiting]
   [fintrack.part.coupon :as coupon]
   [fintrack.part.recurring-form :as recurring-form]
   [fintrack.server.entries :as entries]
   [fintrack.server.months :as server-months]
   [fintrack.state.effect :as effect]
   [fintrack.state.months :as months]
   [fintrack.state.outbox :as outbox]
   [fintrack.state.query :as query]
   [fintrack.state.task :as task]
   [fintrack.state.window :as window]
   [fintrack.ui.button :as button]
   [fintrack.ui.download :as download]
   [fintrack.ui.field :as field]
   [fintrack.ui.files :as files]
   [fintrack.ui.months :as month-choice]
   [fintrack.ui.page :as page]
   [fintrack.ui.typed :as typed]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]))

(def ^:private entries-id "entries")

(def ^:private no-dates
  {:from ""
   :to   ""})

(def ^:private untouched
  "What a person was doing with the entries of a month does not follow them to
   another."
  {:looked-for entries/everything
   :dates      no-dates
   :order      entry-list/usual-order
   :marked     #{}})

(def ^:private first-whole-year
  "While a person types 2026, the browser reports the years 2, 20 and 202."
  "1900-01-01")

;; What the page needs.

(defn- sheet-query
  [month looked-for]
  [:sheet {:month  month
           :filter looked-for}])

(defn- reserved-of
  "What the goals of the month still ask for."
  [state]
  (get-in (query/loaded state [:goals]) [:summary :left-this-month-cents]))

(defn- allowance-remote
  "What can be spent once the goals of the month have their part."
  [state]
  (let [goals (query/remote state [:goals])]
    (if (= :loaded (:phase goals))
      (query/remote state [:allowance (reserved-of state)])
      goals)))

(defn- needs
  [state]
  (let [{:keys [month current]} (months/known state)
        looked-for              (get-in state [:page :looked-for])
        present?                (= month current)]
    (cond-> [[:months] [:categories] [:accounts]]
      month
      (into [(sheet-query month entries/everything)
             (sheet-query month looked-for)
             [:budgets month]])

      ;; What a month does not show is not asked for.
      (and month present?)
      (into [[:goals] [:upcoming]])

      (and month present? (reserved-of state))
      (conj [:allowance (reserved-of state)])

      (and month (not (calendar/before? current month)))
      (conj [:changes month]))))

(defn- listed-query
  [state month]
  (sheet-query month (get-in state [:page :looked-for])))

(defn- keep-sheet
  "The list does not blink while a person types what to look for."
  [state]
  (let [{:keys [month]} (months/known state)]
    (cond-> state
      month (query/keep-last :sheet month (listed-query state month)))))

(defn- follow
  "What a person was looking for waits for them while they see another page."
  [state]
  (let [here (keep-sheet
              (months/follow state #(update % :page merge untouched)))]
    (assoc here
           :looked-at
           (select-keys (:page here) [:looked-for :dates :month]))))

(defn- listed-remote
  [state month]
  (query/remote-or-last state :sheet month (listed-query state month)))

;; What it shows.

(defn- month-question
  [{:keys [month closed]}]
  (let [named (calendar/display-month month)]
    (if closed
      {:kind    :question
       :title   "Reabrir mês"
       :text    (str "Reabrir "
                     named
                     "? Os lançamentos voltam a poder mudar, e o mês sai do "
                     "histórico.")
       :confirm "Reabrir mês"
       :request (server-months/reopening month)}
      {:kind    :question
       :title   "Fechar mês"
       :text    (str "Fechar "
                     named
                     "? Os lançamentos ficam só para leitura até reabrir o "
                     "mês.")
       :confirm "Fechar mês"
       :request (server-months/closing month)})))

(defn- month-actions
  [state {:keys [month]
          :as   sheet}]
  (let [question (month-question sheet)]
    [:div.month-actions
     (button/secondary (:title question) [:window/open question])
     (download/view state {:label words/export-sheet
                           :path  (server-months/file-path month)
                           :name  (str month ".xlsx")})
     (download/view state {:label words/report
                           :path  (server-months/report-path month)
                           :name  (str "fintrack-" month ".pdf")})]))

(defn- deleted-here
  "What was deleted from the month on the screen. A month that lost its last
   entry is gone: the page then shows another one, where the person can still
   change their mind."
  [state {:keys [month months]}]
  (let [deleted (get-in state [:page :deleted])
        from    (some-> (first deleted) :date calendar/month-of)]
    (when (and from
               (or (= from month)
                   (not (some #{from} months))))
      deleted)))

(defn- counted
  [shown total]
  (if (= shown total)
    (str total " no mês")
    (str shown " de " total " no mês")))

(defn- entry-lines
  [state
   {:keys [closed]}
   {:keys [transactions]
    :as   listed}]
  (let [{:keys [order marked]} (:page state)
        total                  (:count listed)]
    (if (empty? transactions)
      (page/nothing (if (zero? total)
                      "Nenhum lançamento neste mês."
                      "Nenhum lançamento com este filtro."))
      (list
       (entry-list/table state
                         {:categories (query/loaded state [:categories])
                          :closed?    closed
                          :marked     marked}
                         (entry-list/ordered order transactions))
       [:p.count (counted (count transactions) total)]))))

(defn- entries-panel
  [state
   shown
   sheet]
  (let [{:keys [looked-for dates order marked]} (:page state)
        listed                                  (listed-remote state
                                                               (:month shown))
        known                                   {:categories
                                                 (query/loaded state
                                                               [:categories])
                                                 :accounts
                                                 (query/loaded state
                                                               [:accounts])}
        deleted                                 (deleted-here state shown)]
    (page/panel
     {:title "Lançamentos"
      :id    entries-id}
     (entry-list/filter-bar (assoc known
                                   :looked-for looked-for
                                   :dates dates
                                   :order order))
     (entry-list/tag-bar (:tag looked-for) (get-in listed [:value :tags]))
     (page/loaded listed #(entry-lines state sheet %))
     (when (and (seq marked) (not (:closed sheet)))
       (selection/bar state
                      (filterv (comp marked :id)
                               (get-in listed [:value :transactions]))
                      known))
     (when (and (empty? marked) (seq deleted))
       (selection/note state deleted)))))

(defn- month-panels
  [state
   {:keys [month current]
    :as   shown}
   sheet]
  (let [categories (query/loaded state [:categories])
        present?   (= month current)]
    (list
     (when (:closed sheet)
       [:p.month-closed "Mês fechado"])
     (overview/figures (:summary sheet))
     (when (pos? (:count sheet))
       (month-actions state sheet))
     (when present?
       (allowance/panel (allowance-remote state)))
     (when present?
       (overview/upcoming state (query/remote state [:upcoming])))
     (overview/spending [:home/open-category] categories (:spending sheet))
     (when-not (calendar/before? current month)
       (overview/changes categories (query/remote state [:changes month])))
     (overview/pressure [:home/open-category]
                        (query/remote state [:budgets month]))
     (entries-panel state shown sheet))))

(def ^:private importing
  {:kind      :upload
   :title     "Importar para os meses em aberto"
   :note      (str "OFX, Excel, LibreOffice ou CSV, do banco ou feito por "
                   "você. Uma planilha só precisa de uma coluna de data e uma "
                   "de valor; se tiver uma coluna Conta, cada lançamento vai "
                   "para a conta com esse nome. Você confere tudo antes de "
                   "gravar.")
   :accept    files/statement
   :multiple? true
   :confirm   "Conferir"
   :sending   [:home/review-files]})

(defn- view
  [state]
  (page/loaded
   (months/shown state)
   (fn [{:keys [month]
         :as   shown}]
     (list
      (page/heading "Planilha"
                    (month-choice/picker shown)
                    (button/secondary coupon/title
                                      [:window/open {:kind :coupon-read}])
                    (button/secondary "Importar extrato"
                                      [:window/open importing])
                    (button/primary "Novo lançamento"
                                    [:home/add-entry month]))
      (waiting/panel (:outbox state))
      (page/loaded
       (query/all state {:categories [:categories]
                         :sheet      (sheet-query month
                                                  entries/everything)})
       #(month-panels state shown (:sheet %)))))))

;; What it does.

(defn- look-for
  [state changes]
  (update-in state [:page :looked-for] merge changes))

(defn- clear-filter
  [state]
  (update state :page merge (select-keys untouched [:looked-for :dates])))

(defn- whole-day
  [written]
  (let [day (calendar/parse-day written)]
    (when (and day (not (calendar/before? day first-whole-year)))
      day)))

(defn- choose-filter
  [state
   property
   code]
  (look-for state
            {property (if (= :direction property)
                        (first (filter #(= code (entries/direction->code %))
                                       entries/directions))
                        (typed/optional-text code))}))

(defn- review-files
  [state
   id
   chosen]
  (task/run state
            (window/task-of {:id id})
            {:request (entries/reviewing chosen)
             :done    [:home/reviewed id]}))

(def page
  "The description of the page."
  {:start  (fn [state]
             (assoc state :page (merge untouched (:looked-at state))))
   :needs  needs
   :follow follow
   :view   view})

(def windows
  "The windows of the page."
  (merge coupon/windows
         {:entry     entry-form/window
          :recurring recurring-form/window
          :receipt   receipt/window
          :review    review/window
          :search    search/window}))

(def handlers
  "What the page does for each action."
  (merge coupon/handlers
         entry-form/handlers
         receipt/handlers
         review/handlers
         search/handlers
         selection/handlers
         {:home/add-entry     (fn [state month]
                                (window/open state
                                             (entry-form/blank
                                              (field/first-day-of
                                               (effect/today state)
                                               month))))
          :home/search        (fn [state written]
                                (look-for state {:search written}))
          :home/filter        choose-filter
          :home/choose-tag    (fn [state tag]
                                (look-for state {:tag tag}))
          :home/type-date     (fn [state property written]
                                (-> state
                                    (assoc-in [:page :dates property] written)
                                    (look-for {property (whole-day written)})))
          :home/choose-order  (fn [state order]
                                (assoc-in state [:page :order] order))
          :home/clear-filter  clear-filter
          :home/open-category (fn [state category]
                                (-> state
                                    clear-filter
                                    (look-for {:category  category
                                               :direction :expense})
                                    ;; Which also brings them into view.
                                    (effect/add [:focus/on entries-id])))
          :home/discard       (fn [state entry-key]
                                (outbox/discard state entry-key nil))
          :home/review-files  review-files
          :home/reviewed      (fn [state id found]
                                (-> state
                                    (window/close id)
                                    (window/open (review/opening
                                                  (:entries found)))))}))
