(ns fintrack.page.home.entries
  "The entries of a month: what they are filtered by, and a line for each one."
  (:require
   [fintrack.page.home.entry-form :as entry-form]
   [fintrack.page.home.receipt :as receipt]
   [fintrack.part.found :as found]
   [fintrack.server.entries :as entries]
   [fintrack.ui.button :as button]
   [fintrack.ui.field :as field]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]))

(def orders
  "The orders in which the entries are listed, the usual one first."
  [{:value "oldest"
    :label "Data"}
   {:value "newest"
    :label "Mais recentes"}
   {:value "largest"
    :label "Maior valor"}])

(def usual-order
  "The services list the oldest first."
  (:value (first orders)))

(defn ordered
  "Puts the entries in an order. The ones that are equal stay as they came.
   - order: the value of one of the orders
   - transactions: the entries"
  [order transactions]
  (case order
    "oldest"  transactions
    "newest"  (sort-by :date #(compare %2 %1) transactions)
    "largest" (sort-by :amount-cents > transactions)))

;; The filter.

(defn- labelled
  [label control]
  [:label label control])

(defn- choice
  [chosen
   property
   options]
  (into [:select {:on {:change [:home/filter property :event/value]}}]
        (map #(page/option (or chosen "") %))
        options))

(defn- date-input
  [written property]
  [:input
   {:type  "date"
    :value written
    :on    {:input [:home/type-date property :event/value]}}])

(defn- category-options
  [categories]
  (cons {:value ""
         :label "Todas"}
        (map (fn [category]
               {:value (:id category)
                :label (names/option category
                                     (names/category categories
                                                     (:id category)))})
             categories)))

(defn- account-options
  [accounts]
  (concat [{:value ""
            :label "Todas"}
           {:value entries/without-account
            :label "Sem conta"}]
          (map (fn [account]
                 {:value (:id account)
                  :label (names/option account (:name account))})
               accounts)))

(defn- direction-options
  []
  (cons {:value ""
         :label "Todos"}
        (map (fn [direction]
               {:value (entries/direction->code direction)
                :label (names/direction->name direction)})
             entries/directions)))

(defn filter-bar
  "Draws what the entries are filtered by.
   - options: the filter, `:looked-for`, the `:dates` as the browser reports
     them, also while a person types one, the `:order`, the `:categories` and
     the `:accounts`"
  [options]
  (let [{:keys [looked-for dates order categories accounts]} options
        {:keys [from to]}                                    dates]
    [:search.filter {:aria-label "Filtro dos lançamentos"}
     (labelled "Buscar"
               [:input
                {:type        "search"
                 :placeholder "Descrição ou nota"
                 :value       (:search looked-for)
                 :on          {:input [:home/search :event/value]}}])
     (labelled (field/label-of :category)
               (choice (:category looked-for)
                       :category
                       (category-options categories)))
     (when (seq accounts)
       (labelled (field/label-of :account)
                 (choice (:account looked-for)
                         :account
                         (account-options accounts))))
     (labelled (field/label-of :direction)
               (choice (entries/direction->code (:direction looked-for))
                       :direction
                       (direction-options)))
     (labelled "De" (date-input from :from))
     (labelled "Até" (date-input to :to))
     (labelled "Ordem"
               (into [:select
                      {:on {:change [:home/choose-order :event/value]}}]
                     (map #(page/option order %))
                     orders))
     (when (or (entries/filtering? looked-for)
               (not= "" from)
               (not= "" to))
       (list
        (button/secondary "Limpar filtro" [:home/clear-filter])
        (button/secondary "Procurar em todos os meses"
                          [:window/open
                           {:kind       :search
                            :looked-for looked-for}])))]))

(defn- part
  [direction amount-cents]
  (when (pos? amount-cents)
    (names/amount {:direction    direction
                   :amount-cents amount-cents})))

(defn tag-bar
  "Draws the tags of the month, each one with what it adds up to. Choosing one
   lists only its entries, and choosing it again lists all.
   - chosen: the chosen tag, or an empty text
   - tags: what each one adds up to"
  [chosen tags]
  (when (seq tags)
    (into [:ul.tags {:aria-label "Etiquetas"}]
          (map (fn [{:keys [tag income-cents expense-cents]
                     :as   total}]
                 (let [chosen? (= tag chosen)]
                   [:li
                    {:replicant/key tag}
                    [:button.tag
                     {:type         "button"
                      :aria-pressed (str chosen?)
                      :on           {:click [:home/choose-tag
                                             (if chosen? "" tag)]}}
                     [:span (str "#" tag)]
                     [:span.tag-total
                      (words/listed (found/many (:count total))
                                    (part :expense expense-cents)
                                    (part :income income-cents))]]])))
          tags)))

;; The lines.

(defn- described
  [closed? {:keys [description installment note]
            :as   entry}]
  (list
   description
   (when-let [{:keys [number]} installment]
     [:span.entry-installment (str number "/" (:count installment))])
   (when (not= "" note)
     [:span.entry-note note])
   (when (:has-receipt entry)
     [:span.entry-note (receipt/link entry)])
   (when (:has-coupon entry)
     [:span.entry-note
      (button/view {:kind   :quiet
                    :label  "Ver itens"
                    :named  (str "Ver itens de " (names/entry entry))
                    :action [:window/open
                             {:kind    :coupon-view
                              :entry   (:id entry)
                              :closed? closed?}]})])))

(defn deleting
  "Returns the question before some entries are deleted.
   - deleted: the entries"
  [deleted]
  (let [howmany                                 (count deleted)
        {:keys [description date amount-cents]} (first deleted)]
    {:kind    :question
     :title   "Excluir lançamento"
     :text    (if (= 1 howmany)
                (str "Excluir “"
                     description
                     "”, de "
                     (calendar/display-day date)
                     ", no valor de "
                     (cents/display amount-cents)
                     "?")
                (str "Excluir os " howmany " lançamentos marcados?"))
     :confirm words/delete
     :request (entries/removing (mapv :id deleted))
     :then    [:home/deleted deleted]}))

(defn- buttons
  [entry]
  (let [named (names/entry entry)]
    (list
     (button/quiet words/edit
                   named
                   [:window/open (entry-form/existing entry)])
     (button/view {:kind   :quiet
                   :label  receipt/title
                   :named  (str "Comprovante de " named)
                   :action [:window/open
                            {:kind  :receipt
                             :entry entry}]})
     (button/quiet words/delete named [:window/open (deleting [entry])]))))

(defn- check-all
  [marked transactions]
  (let [ids  (mapv :id transactions)
        all? (every? marked ids)]
    [:input.table-check
     {:type       "checkbox"
      :aria-label "Marcar todos os da lista"
      :checked    all?
      :on         {:change [:home/mark (if all? #{} (set ids))]}}]))

(defn- check-one
  [marked {:keys [id description date]}]
  (let [marked? (contains? marked id)]
    [:input.table-check
     {:type       "checkbox"
      :aria-label (str "Marcar "
                       description
                       ", "
                       (calendar/display-day date))
      :checked    marked?
      :on         {:change [:home/mark
                            ((if marked? disj conj) marked id)]}}]))

(defn table
  "Draws the entries, one per line. The ones of a closed month can only be read.
   - state: the state
   - options: the `:categories`, whether the month is `:closed?`, and the
     identifiers of the `:marked` ones
   - transactions: the entries"
  [state
   options
   transactions]
  (let [{:keys [categories closed? marked]} options]
    (table/view
     {:key-of :id
      :table  ["table" "entries"]}
     [(when-not closed?
        {:title "Marcar todos os da lista"
         :head  (check-all marked transactions)
         :cell  #(check-one marked %)
         :class "entry-check"
         :label :never})
      {:title (field/label-of :date)
       :cell  (comp calendar/display-day :date)
       :class ["table-date" "entry-day"]}
      {:title (field/label-of :description)
       :cell  #(described closed? %)
       :class ["table-words" "entry-what"]}
      {:title (field/label-of :category)
       :cell  (fn [{:keys [category account]}]
                (list (names/category categories category)
                      (names/account-detail state account)))
       :class "entry-category"}
      {:title    (field/label-of :direction)
       :cell     (comp names/direction->name :direction)
       :class    ["table-muted" "entry-direction"]
       :aligned? true}
      {:title    (field/label-of :amount-cents)
       :cell     names/amount
       :class    ["table-number" "entry-amount"]
       :aligned? true}
      (when-not closed?
        {:title    words/actions
         :cell     buttons
         :class    ["table-actions" "entry-actions"]
         :aligned? true
         :label    :never})]
     transactions)))
