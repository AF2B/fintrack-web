(ns fintrack.page.accounts
  "Where the money is, what each card charges, and the money that changed
   place."
  (:require
   [fintrack.page.accounts.forms :as forms]
   [fintrack.page.accounts.statements :as statements]
   [fintrack.server.accounts :as accounts]
   [fintrack.state.query :as query]
   [fintrack.ui.button :as button]
   [fintrack.ui.field :as field]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]))

(defn- in-use
  [known]
  (remove :removed known))

(defn- cards-of
  [state]
  (filter :card (in-use (query/loaded state [:accounts]))))

(defn- needs
  [state]
  (into [[:accounts] [:transfers]]
        (map (fn [{:keys [id]}]
               [:statements id]))
        (cards-of state)))

(defn- deleting
  [{:keys [id]
    :as   account}]
  {:kind    :question
   :title   "Excluir conta"
   :text    (str "Excluir a conta “"
                 (:name account)
                 "”? Os lançamentos dela continuam na planilha, com o nome "
                 "dela.")
   :confirm words/delete
   :request (accounts/removing id)})

(defn- named
  [{:keys [card]
    :as   account}]
  (list (:name account)
        (when card
          (page/detail (str "Cartão · fecha dia "
                            (:closing-day card)
                            ", vence dia "
                            (:due-day card))))))

(defn- account-table
  [known]
  (table/stacked :id
                 [(table/heading (field/label-of :name) named)
                  (table/number "Saldo hoje"
                                (comp cents/display :balance-cents))
                  (table/number "Valor inicial"
                                (comp cents/display :initial-cents))
                  (table/actions
                   (fn [account]
                     (list
                      (button/quiet words/edit
                                    (:name account)
                                    [:window/open (forms/changing account)])
                      (button/quiet words/delete
                                    (:name account)
                                    [:window/open (deleting account)]))))]
                 known))

(defn- accounts-panel
  [known]
  (if (empty? known)
    (page/panel {:title "Onde está o dinheiro"}
                (page/nothing
                 (str "Nenhuma conta. Crie uma para cada lugar onde você "
                      "guarda dinheiro, como o banco e a carteira.")))
    (page/panel {:title "Onde está o dinheiro"}
                [:p
                 (str "O saldo é o de hoje. Lançamentos sem conta não entram "
                      "em nenhum deles.")]
                (account-table known))))

(defn- removing-transfer
  [id
   from
   to]
  {:kind    :question
   :title   "Excluir transferência"
   :text    (str "Excluir a transferência de “"
                 from
                 "” para “"
                 to
                 "”? O dinheiro volta para a primeira.")
   :confirm words/delete
   :request (accounts/removing-transfer id)})

(defn- transfer-actions
  [known {:keys [id from to date]
          :as   transfer}]
  (let [origin      (names/account known from)
        destination (names/account known to)
        route       (str origin
                         ", "
                         destination
                         ", "
                         (calendar/display-day date))]
    (list
     (button/quiet words/edit
                   route
                   [:window/open (forms/correcting transfer)])
     (button/quiet words/delete
                   route
                   [:window/open
                    (removing-transfer id origin destination)]))))

(defn- transfer-table
  [known transfers]
  (table/stacked :id
                 [(table/date (field/label-of :date)
                              (comp calendar/display-day :date))
                  (table/words (field/label-of :from)
                               (fn [{:keys [from note]}]
                                 (list (names/account known from)
                                       (when (not= "" note)
                                         (page/detail note)))))
                  (table/text (field/label-of :to)
                              #(names/account known (:to %)))
                  (table/number (field/label-of :amount-cents)
                                (comp cents/display :amount-cents))
                  (table/actions #(transfer-actions known %))]
                 transfers))

(defn- transfers-panel
  [state known]
  (page/panel
   {:title "Transferências"}
   (page/loaded (query/remote state [:transfers])
                #(if (empty? %)
                   (page/nothing
                    (str "Nenhuma transferência. Passar dinheiro de uma conta "
                         "para outra não conta como gasto."))
                   (transfer-table known %)))))

(defn- view
  [state]
  (page/loaded
   (query/remote state [:accounts])
   (fn [known]
     (let [usable    (in-use known)
           transfer? (<= forms/fewest-accounts (count usable))]
       (list
        (page/heading "Contas"
                      (when transfer?
                        (button/secondary "Transferir"
                                          [:window/open
                                           (forms/transferring)]))
                      (button/primary "Nova conta"
                                      [:window/open (forms/changing nil)]))
        (accounts-panel usable)
        (map #(statements/panel state % transfer?) (filter :card usable))
        (transfers-panel state known))))))

(def page
  "The description of the page."
  {:needs needs
   :view  view})

(def windows
  "The windows of the page."
  (merge forms/windows statements/windows))

(def handlers
  "What the page does for each action."
  forms/handlers)
