(ns fintrack.page.accounts.forms
  "The forms of an account and of a transfer."
  (:require
   [fintrack.server.accounts :as accounts]
   [fintrack.state.effect :as effect]
   [fintrack.state.query :as query]
   [fintrack.state.window :as window]
   [fintrack.ui.field :as field]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.ui.typed :as typed]
   [fintrack.ui.window :as form]
   [fintrack.value.cents :as cents]))

(def fewest-accounts
  "With only one account, there is nowhere to send money to."
  2)

(def ^:private name-limit 40)

(def ^:private note-limit 1000)

(def ^:private first-day 1)

(def ^:private last-day 31)

;; An account.

(defn changing
  "Returns the window of an account.
   - account: the account, or nil for a new one"
  [account]
  {:kind    :account
   :account account
   :card?   (some? (:card account))})

(defn- card-day
  [refused
   field-name
   initial]
  (field/number (field/named field-name refused)
                {:initial initial
                 :min     first-day
                 :max     last-day}))

(defn- card-fields
  [{:keys [id account card?]} refused]
  (let [{:keys [card]} account]
    (page/joined
     [:label
      [:input
       {:type    "checkbox"
        :checked card?
        :on      {:change [:account/mark-card id :event/checked]}}]
      " É um cartão de crédito"]
     (when card?
       (list (card-day refused :closing-day (:closing-day card))
             (card-day refused :due-day (:due-day card)))))))

(defn- account-fields
  [_
   {:keys [account]
    :as   shown}
   refused]
  (list
   (field/text (field/named :name refused) (:name account) name-limit)
   (field/input (assoc (field/named :initial-cents refused) :required? false)
                {:autocomplete  "off"
                 :placeholder   "Antes do primeiro lançamento. Use - se devia"
                 :default-value (some-> (:initial-cents account)
                                        cents/write)})
   (card-fields shown refused)))

(defn- account-of
  "The days only exist for a card."
  [{:keys [closing-day due-day]
    :as   written}]
  (cond-> (select-keys written [:name :initial-cents])
    closing-day (assoc :card {:closing-day closing-day
                              :due-day     due-day})))

(defn- submit-account
  [state
   shown
   written]
  (let [readers (cond-> {:name          typed/text
                         :initial-cents typed/signed-amount}
                  (:card? shown) (assoc :closing-day typed/whole
                                        :due-day typed/whole))]
    (form/submit-checked
     state
     shown
     (typed/values written readers)
     (fn [checked found]
       (let [account (account-of found)
             id      (get-in shown [:account :id])]
         (window/submit checked
                        shown
                        (if id
                          (accounts/updating id account)
                          (accounts/creating account))))))))

;; A transfer.

(defn transferring
  "Returns the window of a new transfer."
  []
  {:kind :transfer})

(defn paying
  "Returns the window of the payment of a card.
   - card-id: the account of the card
   - amount-cents: how much"
  [card-id amount-cents]
  {:kind         :transfer
   :to           card-id
   :amount-cents amount-cents})

(defn correcting
  "Returns the window that corrects a transfer.
   - transfer: the transfer"
  [transfer]
  {:kind     :transfer
   :transfer transfer})

(defn- usual-source
  "A card is paid with money, and only rarely with another card."
  [to known]
  (let [others (remove #(= to (:id %)) known)]
    (:id (or (first (remove :card others))
             (first others)))))

(defn- usable
  "A removed account stays in the transfers that it already has."
  [state {:keys [transfer]}]
  (remove #(and (:removed %)
                (not= (:id %) (:from transfer))
                (not= (:id %) (:to transfer)))
          (query/loaded state [:accounts])))

(defn- start-of
  [state {:keys [transfer to amount-cents]
          :as   shown}]
  (or transfer
      (let [known       (usable state shown)
            destination (or to (:id (second known)))]
        {:from         (usual-source destination known)
         :to           destination
         :amount-cents amount-cents
         :date         (effect/today state)})))

(defn- transfer-fields
  [state
   shown
   refused]
  (let [{:keys [from to amount-cents date note]} (start-of state shown)
        choices                                  (map (fn [account]
                                                        {:value (:id account)
                                                         :label
                                                         (names/option
                                                          account
                                                          (:name account))})
                                                      (usable state shown))]
    (list
     (field/choice (field/named :from refused) from choices)
     (field/choice (field/named :to refused) to choices)
     (field/amount (field/named :amount-cents refused) amount-cents)
     (field/day (field/named :date refused) date)
     (field/text (assoc (field/named :note refused) :required? false)
                 note
                 note-limit))))

(defn- checked-transfer
  [written]
  (let [{:keys [value]
         :as   checked} (typed/values written
                                      {:from         typed/text
                                       :to           typed/text
                                       :amount-cents typed/amount
                                       :date         typed/day
                                       :note         typed/text})]
    (if (and value (= (:from value) (:to value)))
      (typed/refuse :to)
      checked)))

(defn- submit-transfer
  [state
   {:keys [id transfer]
    :as   shown}
   written]
  (form/submit-checked state
                       shown
                       (checked-transfer written)
                       #(window/submit %1
                                       shown
                                       (if transfer
                                         (accounts/updating-transfer
                                          (:id transfer)
                                          %2)
                                         (accounts/creating-transfer id
                                                                     %2)))))

(def windows
  "The windows of both forms."
  {:account  {:title  (fn [_ {:keys [account]}]
                        (if account "Editar conta" "Nova conta"))
              :fields account-fields
              :submit submit-account}
   :transfer {:title  (fn [_ {:keys [transfer]}]
                        (if transfer "Editar transferência" "Transferir"))
              :needs  (constantly [[:accounts]])
              :fields transfer-fields
              :submit submit-transfer}})

(def handlers
  "What the forms do for each action."
  {:account/mark-card (fn [state id card?]
                        (window/change state id assoc :card? card?))})
