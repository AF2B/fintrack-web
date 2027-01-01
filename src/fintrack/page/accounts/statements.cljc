(ns fintrack.page.accounts.statements
  "The statements of a credit card, and the entries of each one."
  (:require
   [fintrack.page.accounts.forms :as forms]
   [fintrack.part.found :as found]
   [fintrack.state.query :as query]
   [fintrack.ui.button :as button]
   [fintrack.ui.field :as field]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]))

(defn situation
  "Says what happens to a statement.
   - previous: the one before it, or nil
   - statement: the statement"
  [previous statement]
  (let [{:keys [amount-cents remaining-cents scheduled-cents]} statement]
    (cond
      (and (:closed statement)
           (or (not (pos? amount-cents)) (pos? remaining-cents)))
      "Fechada"

      (and (:closed statement) (pos? scheduled-cents))
      "Pagamento agendado"

      (:closed statement)
      "Paga"

      ;; The open statement comes right after the last closed one.
      (:closed previous true)
      "Aberta"

      :else
      "Futura")))

(defn- described
  [{:keys [amount-cents
           remaining-cents
           scheduled-cents
           carried-cents
           said]}]
  (let [owes? (pos? remaining-cents)]
    (list
     said
     (when (and owes? (< remaining-cents amount-cents))
       (page/detail (str "Falta " (cents/display remaining-cents))))
     (when (and owes? (pos? scheduled-cents))
       (page/detail (str (cents/display scheduled-cents) " agendados")))
     (when (pos? carried-cents)
       (page/detail (str "Mais "
                         (cents/display carried-cents)
                         " de antes destas faturas"))))))

(defn- buttons
  [card-id
   pay?
   {:keys [due-on closes-on payable-cents]
    :as   statement}]
  (let [due-day (calendar/display-day due-on)]
    (list
     (when (pos? (:count statement))
       (button/view {:kind   :quiet
                     :label  "Lançamentos"
                     :named  (str "Lançamentos da fatura de " due-day)
                     :action [:window/open {:kind      :statement-entries
                                            :card      card-id
                                            :due-on    due-on
                                            :closes-on closes-on}]}))
     (when (and pay? (pos? payable-cents))
       (button/view {:kind   :quiet
                     :label  "Pagar"
                     :named  (str "Pagar a fatura de " due-day)
                     :action [:window/open
                              (forms/paying card-id payable-cents)]})))))

(defn- statement-table
  [card-id
   pay?
   statements]
  (table/stacked :closes-on
                 [(assoc (table/date "Vence em"
                                     (comp calendar/display-day :due-on))
                         :heading? true
                         :label :always)
                  (table/number (field/label-of :amount-cents)
                                (comp cents/display :amount-cents))
                  (table/date "Fecha em"
                              (comp calendar/display-day :closes-on))
                  (table/muted "Situação" described)
                  (table/actions #(buttons card-id pay? %))]
                 (map #(assoc %2 :said (situation %1 %2))
                      (cons nil statements)
                      statements)))

(defn panel
  "Draws the statements of a card.
   - state: the state
   - card: the account of the card
   - pay?: whether there is another account to pay it with"
  [state
   card
   pay?]
  (let [{:keys [id]} card]
    (page/panel
     {:title (str "Faturas · " (:name card))}
     [:p
      (str "Compra no dia do fechamento entra na fatura seguinte. Pagar é uma "
           "transferência para o cartão: não conta como gasto de novo, e "
           "cobre primeiro a fatura mais antiga.")]
     (page/loaded (query/remote state [:statements id])
                  #(statement-table id pay? %)))))

(defn- title-of
  [{:keys [due-on]}]
  (str "Lançamentos da fatura de " (calendar/display-day due-on)))

(defn- entries-query
  [{:keys [card closes-on]}]
  [:statement-entries {:card      card
                       :closes-on closes-on}])

(defn- entries-body
  [state {:keys [id]
          :as   shown}]
  (page/joined
   (page/loaded (query/all state {:categories [:categories]
                                  :entries    (entries-query shown)})
                (fn [{:keys [categories entries]}]
                  (found/view {:label      (title-of shown)
                               :categories categories}
                              entries)))
   [:div.buttons {:replicant/key :buttons}
    (button/secondary words/close [:window/close id])]))

(def windows
  "The window with the entries of a statement."
  {:statement-entries {:title (fn [_ shown]
                                (title-of shown))
                       :wide? true
                       :needs (fn [_ shown]
                                [[:categories] (entries-query shown)])
                       :body  entries-body}})
