(ns fintrack.page.journal
  "Goes back in time: a month as it was on any day, and every action, to undo
   it."
  (:require
   [clojure.string :as str]
   [fintrack.page.journal.differences :as differences]
   [fintrack.page.journal.journey :as journey]
   [fintrack.server.journal :as journal]
   [fintrack.state.effect :as effect]
   [fintrack.state.months :as months]
   [fintrack.state.query :as query]
   [fintrack.ui.button :as button]
   [fintrack.ui.field :as field]
   [fintrack.ui.months :as month-choice]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]))

(def ^:private newest
  "The actions that nobody followed yet."
  [:journal nil])

(defn- older-query
  [state]
  [:journal (get-in state [:page :older])])

(defn- chosen
  "The instants to compare, or what is wrong with them. Nothing until the
   month and the start of the journal are here."
  [state]
  (let [{:keys [month]}       (months/known state)
        {:keys [known-since]} (query/loaded state newest)]
    (when (and month known-since)
      (journey/instants (get-in state [:page :journey])
                        {:today       (effect/today state)
                         :known-since known-since
                         :month       month}))))

(defn- needs
  [state]
  (let [{:keys [instants]} (chosen state)]
    (cond-> [[:months] [:categories] [:accounts] newest (older-query state)]
      instants (conj [:comparison instants]))))

(defn- known-names
  [state]
  {:categories (query/loaded state [:categories])
   :accounts   (query/loaded state [:accounts])})

;; A month on another day.

(defn- day-field
  [state
   property
   label
   written]
  [:label label
   [:input
    {:type  "date"
     :min   (:known-since (query/loaded state newest))
     :max   (effect/today state)
     :value written
     :on    {:input [:journal/travel property :event/value]}}]])

(defn- on-day
  [day]
  (str "Em " (calendar/display-day day)))

(defn- summary-table
  [{:keys [on until]}
   before
   after]
  (table/stacked
   :property
   [(table/heading "Resumo do mês" :title)
    (table/number (on-day on)
                  #(cents/display (get before (:property %))))
    (table/number (if until (on-day until) "Agora")
                  #(cents/display (get after (:property %))))]
   [{:title    "Saldo"
     :property :balance-cents}
    {:title    "Entradas"
     :property :income-cents}
    {:title    "Saídas"
     :property :expense-cents}]))

(defn- entry-table
  [{:keys [categories]} entries]
  (table/scrolling :id
                   [(table/date (field/label-of :date)
                                (comp calendar/display-day :date))
                    (table/words (field/label-of :description) :description)
                    (table/text (field/label-of :category)
                                #(names/category categories (:category %)))
                    (table/number (field/label-of :amount-cents)
                                  names/amount)]
                   entries))

(defn- comparison
  [known
   instants
   {:keys [before after differences]}]
  (let [{:keys [transactions]} before]
    (list
     (summary-table instants (:summary before) after)
     [:h3.inflation-heaviest "O que mudou"]
     (if (empty? differences)
       (page/nothing
        "Nenhum lançamento deste mês mudou entre os dois momentos.")
       (into [:ul.changes.journal-differences]
             (map (fn [difference]
                    [:li (differences/sentence known difference)]))
             differences))
     (when (seq transactions)
       [:details.journal-entries
        [:summary
         (str "Os lançamentos em "
              (calendar/display-day (:on instants))
              ": "
              (:count before))]
        (entry-table known transactions)]))))

(defn- month-panel
  [state]
  (let [{:keys [instants problem]} (chosen state)
        {:keys [on until]}         (get-in state [:page :journey])]
    (page/panel
     {:title "O mês em outro dia"}
     [:p.explanation
      (str "Como o mês estava no fim de um dia, e o que mudou desde então. Sem "
           "um segundo dia, a comparação é com agora.")]
     [:div.filter
      (day-field state
                 :on
                 "Como estava em"
                 (or on (:on instants) ""))
      (day-field state :until "Comparar com" until)]
     (if problem
       [:p.change-problem problem]
       (page/loaded (query/remote state [:comparison instants])
                    #(comparison (known-names state) instants %))))))

;; Every action.

(defn- part
  [howmany participle]
  (cond
    (zero? howmany) nil
    (= 1 howmany)   (str "1 lançamento " participle)
    :else           (str howmany " lançamentos " participle "s")))

(defn- counted
  [{:keys [created changed removed]}]
  (str/join ", "
            (filter some?
                    [(part created "criado")
                     (part changed "alterado")
                     (part removed "excluído")])))

(defn- undoing
  [{:keys [id at removed]
    :as   action}]
  {:kind    :question
   :title   "Desfazer ação"
   :text    (str "Desfazer a ação de "
                 (calendar/display-moment at)
                 " ("
                 (counted action)
                 ")? Os lançamentos voltam a ser como antes dela."
                 (when (pos? removed)
                   (str " O comprovante e o cupom de um lançamento excluído há "
                        "mais de 10 minutos não voltam.")))
   :confirm words/undo
   :request (journal/undoing id)})

(defn- changes-of
  [known {:keys [created changed removed entries]
          :as   action}]
  (let [others (- (+ created changed removed) (count entries))]
    (list
     (counted action)
     (into [:ul.journal-changes]
           (map (fn [difference]
                  [:li (differences/sentence known difference)]))
           entries)
     (when (pos? others)
       (page/detail (str "E mais " others "."))))))

(defn- action-table
  [known actions]
  (table/stacked :id
                 [(table/date "Quando" (comp calendar/display-moment :at))
                  (table/words "O que mudou" #(changes-of known %))
                  (table/actions
                   (fn [action]
                     (when (:can-undo action)
                       (button/quiet words/undo
                                     (counted action)
                                     [:window/open (undoing action)]))))]
                 actions))

(defn- action-panel
  [state {:keys [known-since actions]
          :as   found}]
  (let [older (:next found)]
    (page/panel
     {:title "Ações"}
     [:p.explanation
      (str "Tudo o que criou, mudou ou excluiu lançamentos desde "
           (calendar/display-day known-since)
           ". Uma ação desfeita também pode ser desfeita.")]
     (if (empty? actions)
       (page/nothing "Nenhuma alteração guardada ainda.")
       (action-table (known-names state) actions))
     [:div.journal-pages
      (when (get-in state [:page :older])
        (button/secondary "Voltar às mais recentes" [:journal/show nil]))
      (when older
        (button/secondary "Mais antigas" [:journal/show older]))])))

(defn- view
  [state]
  (page/loaded
   (months/shown state)
   (fn [shown]
     (list
      (page/heading "Alterações" (month-choice/picker shown))
      (page/loaded (query/remote state newest)
                   (constantly (month-panel state)))
      (page/loaded (query/remote state (older-query state))
                   #(action-panel state %))))))

(def page
  "The description of the page."
  {:start #(assoc % :page {:journey journey/start})
   :needs needs
   :view  view})

(def handlers
  "What the page does for each action."
  {:journal/travel (fn [state property written]
                     (assoc-in state [:page :journey property] written))
   :journal/show   (fn [state older]
                     (assoc-in state [:page :older] older))})
