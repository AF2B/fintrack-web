(ns fintrack.page.home.review
  "Lists the entries of a file before they are recorded. What the person seems
   to have already starts out. Its window has the `:lines`, each one with its
   `:entry` and whether it is `:chosen?`, how many are `:shown`, and the
   `:account` that receives the entries: nil for none, an identifier, or
   `from-file`."
  (:require
   [clojure.string :as str]
   [fintrack.server.accounts :as accounts]
   [fintrack.server.entries :as entries]
   [fintrack.state.months :as months]
   [fintrack.state.query :as query]
   [fintrack.state.task :as task]
   [fintrack.state.window :as window]
   [fintrack.ui.button :as button]
   [fintrack.ui.field :as field]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.ui.typed :as typed]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]))

(def ^:private page-size
  "How many lines are drawn at a time: a year of statements has thousands."
  100)

(def ^:private from-file
  "The account is the one that the file tells for each entry."
  "file")

(defn- accounts-in-file?
  [lines]
  (boolean (some (comp :account :entry) lines)))

(defn opening
  "Returns the window.
   - found: the entries of the file"
  [found]
  (let [lines (mapv (fn [{:keys [closed repeats]
                          :as   entry}]
                      {:entry   entry
                       :chosen? (and (not closed) (nil? repeats))})
                    found)]
    {:kind    :review
     :lines   lines
     :shown   page-size
     :account (when (accounts-in-file? lines)
                from-file)}))

(defn- in-account
  [account entry]
  (if (= from-file account)
    entry
    (assoc entry :account account)))

;; The accounts that only the file knows.

(defn- same-name?
  [one other]
  (= (str/lower-case one) (str/lower-case other)))

(defn- unknown-names
  "Each name once, however it is written."
  [lines]
  (->> lines
       (keep (comp :name :unknown-account :entry))
       (reduce (fn [known found]
                 (if (some #(same-name? found %) known)
                   known
                   (conj known found)))
               [])))

(defn- account-task
  [shown]
  (conj (window/task-of shown) :account))

(defn- create-account
  [state
   id
   account-name]
  (task/run state
            (account-task {:id id})
            {:request  (accounts/creating {:name          account-name
                                           :initial-cents 0})
             :changes? true
             :done     [:review/account-created id account-name]}))

(defn- put-in
  "Puts a line in the account that was created for it."
  [account-name
   account-id
   line]
  (let [unknown (get-in line [:entry :unknown-account])]
    (if (and unknown (same-name? account-name (:name unknown)))
      (update line
              :entry
              #(-> %
                   (dissoc :unknown-account)
                   (assoc :account account-id :note (:note unknown))))
      line)))

(defn- offer
  [state {:keys [id lines]
          :as   shown}]
  (let [task-id  (account-task shown)
        running? (task/running? state task-id)
        unknown  (unknown-names lines)]
    (when (seq unknown)
      [:div.review-unknown
       [:p
        (str "O arquivo cita contas que você ainda não tem. Uma conta nova "
             "começa com zero.")]
       (page/failure (task/failure state task-id))
       (into [:div.review-names]
             (map (fn [found]
                    (button/view {:kind      :secondary
                                  :label     (str "Criar a conta " found)
                                  :disabled? running?
                                  :action    [:review/create-account
                                              id
                                              found]})))
             unknown)])))

;; The lines.

(defn- change-lines
  [state
   id
   how]
  (window/change state id update :lines (partial mapv how)))

(defn- recategorize
  "The same shop is usually of the same category."
  [state
   id
   place
   category]
  (let [same    (juxt :description :direction)
        changed (get-in (window/by-id state id) [:lines place :entry])]
    (change-lines state
                  id
                  #(if (= (same changed) (same (:entry %)))
                     (assoc-in % [:entry :category] category)
                     %))))

(defn- notes
  [lines]
  (let [found    (map :entry lines)
        closed   (count (filter :closed found))
        repeated (count (filter :repeats (remove :closed found)))]
    [:div.review-notes
     (when (pos? repeated)
       [:p
        (if (= 1 repeated)
          "1 parece já lançado e ficou desmarcado."
          (str repeated " parecem já lançados e ficaram desmarcados."))])
     (when (pos? closed)
       [:p
        (if (= 1 closed)
          "1 é de um mês fechado. Reabra o mês para importar."
          (str closed
               " são de meses fechados. Reabra o mês para importar."))])
     [:p
      (str "Trocar uma categoria vale para todos os que têm a mesma "
           "descrição.")]]))

(defn- account-choice
  [state {:keys [id lines account]}]
  (let [told?   (accounts-in-file? lines)
        known   (field/account-choices nil (query/loaded state [:accounts]))
        choices (concat (when told?
                          [{:value from-file
                            :label "A que está no arquivo"}])
                        [{:value ""
                          :label "Sem conta"}]
                        known)]
    (when (or told? (seq known))
      [:label.review-account
       "Conta do extrato"
       (into [:select.compact-select.review-account-choice
              {:on {:change [:review/choose-account id :event/value]}}]
             (map #(page/option (or account "") %))
             choices)])))

(defn- about
  [{:keys [description date]}]
  (str description ", " (calendar/display-day date)))

(defn- category-choice
  [categories
   id
   {:keys [place entry]}]
  (let [{:keys [category closed]} entry]
    (into [:select.compact-select.review-category
           {:aria-label (str "Categoria de " (about entry))
            :disabled   closed
            :on         {:change [:review/recategorize
                                  id
                                  place
                                  :event/value]}}]
          (map (fn [option]
                 (page/option category
                              {:value (:id option)
                               :label (names/option
                                       option
                                       (names/category categories
                                                       (:id option)))})))
          (names/selectable category categories))))

(defn- described
  [state {:keys [description account closed repeats note]}]
  (list description
        (names/account-detail state account)
        (when closed
          (page/detail "Mês fechado"))
        (when repeats
          (page/detail (str "Já lançado: " repeats)))
        (when (not= "" note)
          (page/detail note))))

(defn- choose-all
  [id lines]
  (let [selectable (remove (comp :closed :entry) lines)]
    [:input.table-check
     {:type       "checkbox"
      :aria-label "Marcar todos"
      :checked    (and (boolean (seq selectable))
                       (every? :chosen? selectable))
      :disabled   (empty? selectable)
      :on         {:change [:review/choose-all id :event/checked]}}]))

(defn- choose-one
  [id {:keys [place entry chosen?]}]
  [:input.table-check
   {:type       "checkbox"
    :aria-label (str "Importar " (about entry))
    :checked    chosen?
    :disabled   (:closed entry)
    :on         {:change [:review/choose id place :event/checked]}}])

(defn- line-table
  "The lines never move, and two of them can be equal: only the place tells
   them apart."
  [state {:keys [id lines shown account]}]
  (let [categories (query/loaded state [:categories])
        entry-of   #(in-account account (:entry %))]
    (table/view {:key-of   :place
                 :frame    ["table-frame" "table-tall"]
                 :class-of #(when-not (:chosen? %)
                              "review-left")}
                [{:title "Marcar todos"
                  :head  (choose-all id lines)
                  :cell  #(choose-one id %)
                  :label :never}
                 (table/date (field/label-of :date)
                             (comp calendar/display-day :date entry-of))
                 (table/words (field/label-of :description)
                              #(described state (entry-of %)))
                 (table/text (field/label-of :category)
                             #(category-choice categories id %))
                 (table/number (field/label-of :amount-cents)
                               (comp names/amount entry-of))]
                (take shown (map-indexed #(assoc %2 :place %1) lines)))))

(defn- save-label
  [howmany]
  (if (= 1 howmany)
    "Gravar 1 lançamento"
    (str "Gravar " howmany " lançamentos")))

(defn- body
  [state {:keys [id lines shown]
          :as   review}]
  (let [task-id  (window/task-of review)
        running? (task/running? state task-id)
        total    (count lines)
        hidden   (- total shown)
        chosen   (count (filter :chosen? lines))]
    (page/joined
     (notes lines)
     (offer state review)
     (account-choice state review)
     (line-table state review)
     (when (pos? hidden)
       [:div.review-more
        (button/quiet (str "Mostrar mais " (min hidden page-size))
                      nil
                      [:review/show-more id])])
     [:p.count (str chosen " de " total " marcados")]
     (page/failure (task/failure state task-id))
     [:div.buttons {:replicant/key :buttons}
      (button/secondary words/cancel [:window/close id])
      (button/view {:kind      :primary
                    :label     (if running? words/saving (save-label chosen))
                    :disabled? (or running? (zero? chosen))
                    :action    [:review/save id]})])))

(defn- save
  [state id]
  (let [{:keys [lines account]
         :as   shown} (window/by-id state id)
        chosen        (mapv #(in-account account (:entry %))
                            (filter :chosen? lines))]
    (task/run state
              (window/task-of shown)
              {:request  (entries/recording-batch id chosen)
               :changes? true
               ;; The services sort them by day.
               :done     [:review/saved id (:date (peek chosen))]})))

(defn- saved
  [state
   id
   last-day
   _]
  (-> state
      (months/choose (calendar/month-of last-day))
      (window/close id)))

(def window
  "The description of the window."
  {:title "Conferir lançamentos"
   :wide? true
   :needs (constantly [[:categories] [:accounts]])
   :body  body})

(def handlers
  "What the window does for each action."
  {:review/choose          (fn [state id place chosen?]
                             (window/change state
                                            id
                                            assoc-in
                                            [:lines place :chosen?]
                                            chosen?))
   :review/choose-all      (fn [state id chosen?]
                             (change-lines state
                                           id
                                           #(assoc %
                                                   :chosen?
                                                   (and chosen?
                                                        (not (get-in
                                                              %
                                                              [:entry
                                                               :closed]))))))
   :review/recategorize    recategorize
   :review/choose-account  (fn [state id chosen]
                             (window/change state
                                            id
                                            assoc
                                            :account
                                            (typed/optional-text chosen)))
   :review/create-account  create-account
   :review/account-created (fn [state id account-name created]
                             (-> state
                                 (change-lines id
                                               #(put-in account-name
                                                        (:id created)
                                                        %))
                                 (window/change id assoc :account from-file)))
   :review/show-more       (fn [state id]
                             (window/change state
                                            id
                                            update
                                            :shown
                                            + page-size))
   :review/save            save
   :review/saved           saved})
