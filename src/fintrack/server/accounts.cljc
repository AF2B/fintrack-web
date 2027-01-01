(ns fintrack.server.accounts
  "Accounts, the statements of the cards and the transfers between accounts."
  (:require
   [fintrack.codec :as codec]
   [fintrack.http :as http]))

(def ^:private card
  (codec/object {:closing-day codec/whole
                 :due-day     codec/whole}))

(def ^:private input-properties
  {:name          codec/text
   :initial-cents codec/whole
   :card          (codec/optional card)})

(def ^:private input (codec/object input-properties))

(def accounts
  "The places where money is kept. A removed one still names its old entries."
  (codec/many (codec/object (assoc input-properties
                                   :id codec/text
                                   :removed codec/flag
                                   :balance-cents codec/whole))))

(def statements
  "The statements of a card. The `:scheduled-cents` are payments with a day
   that has not come yet. The `:carried-cents` are debt from before the first
   statement of the list, which has it."
  (codec/many (codec/object {:closes-on       codec/day
                             :due-on          codec/day
                             :count           codec/whole
                             :amount-cents    codec/whole
                             :remaining-cents codec/whole
                             :scheduled-cents (codec/or-else codec/whole 0)
                             :carried-cents   (codec/or-else codec/whole 0)
                             :payable-cents   (codec/or-else codec/whole 0)
                             :closed          codec/flag})))

(def ^:private transfer-properties
  {:from         codec/text
   :to           codec/text
   :amount-cents codec/whole
   :date         codec/day
   :note         codec/text})

(def ^:private transfer-input (codec/object transfer-properties))

(def transfers
  "Money that went from an account to another one."
  (codec/many (codec/object (assoc transfer-properties :id codec/text))))

(def reading
  "Reads the accounts."
  (http/reading "/accounts" accounts))

(defn- account-path
  [id]
  (str "/accounts/" id))

(defn- transfer-path
  [id]
  (str "/transfers/" id))

(defn creating
  "Creates an account. The answer has its `:id`.
   - account: what a person tells about it"
  [account]
  (-> (http/reading "/accounts" (codec/object {:id codec/text}))
      (assoc :method :post)
      (http/with-body input account)))

(defn updating
  "Changes an account.
   - id: the account
   - account: what a person tells about it"
  [id account]
  (http/with-body (http/sending :put (account-path id)) input account))

(defn removing
  "Removes an account.
   - id: the account"
  [id]
  (http/sending :delete (account-path id)))

(defn reading-statements
  "Reads the statements of a card, the oldest first.
   - card-id: the account of the card"
  [card-id]
  (http/reading (str (account-path card-id) "/statements") statements))

(def reading-transfers
  "Reads the transfers."
  (http/reading "/transfers" transfers))

(defn creating-transfer
  "Records a transfer.
   - request-key: names the request
   - transfer: what a person tells about it"
  [request-key transfer]
  (assoc (http/with-body (http/sending :post "/transfers")
           transfer-input
           transfer)
         :key request-key))

(defn updating-transfer
  "Changes a transfer.
   - id: the transfer
   - transfer: what a person tells about it"
  [id transfer]
  (http/with-body (http/sending :put (transfer-path id))
    transfer-input
    transfer))

(defn removing-transfer
  "Removes a transfer.
   - id: the transfer"
  [id]
  (http/sending :delete (transfer-path id)))
