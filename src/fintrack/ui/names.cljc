(ns fintrack.ui.names
  "How the screen calls what the services know by a code or an identifier."
  (:require
   [fintrack.state.query :as query]
   [fintrack.ui.page :as page]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]))

(defn- by-id
  [known id]
  (first (filter #(= id (:id %)) known)))

(defn account
  "Returns the name of an account.
   - accounts: the accounts
   - id: the account"
  [accounts id]
  (:name (by-id accounts id) "Conta excluída"))

(defn account-detail
  "Draws the account of an item, below it. Silent until the accounts are known:
   before that, any of them would look removed.
   - state: the state
   - id: the account, or nil"
  [state id]
  (let [accounts (query/loaded state [:accounts])]
    (when (and id accounts)
      (page/detail (account accounts id)))))

(defn category
  "Returns the icon and the name of a category.
   - categories: the categories
   - id: the category"
  [categories id]
  (if-let [{:keys [icon label]} (by-id categories id)]
    (str icon " " label)
    id))

(defn option
  "Returns an option of a list. One that was removed says so: another one may
   have the same name now.
   - known: the account or the category
   - label: its name"
  [known label]
  (if (:removed known)
    (str label " (excluída)")
    label))

(defn selectable
  "Returns the accounts or the categories that can be chosen: the removed ones
   only serve what already uses them.
   - current: the one in use, or nil
   - known: every one of them"
  [current known]
  (remove #(and (:removed %) (not= current (:id %))) known))

(defn only-income?
  "Whether a category is only of money that comes in, such as a salary.
   - categories: the categories
   - id: the category"
  [categories id]
  (boolean (:income (by-id categories id))))

(def direction->name
  "How each direction is called."
  {:expense "Saída"
   :income  "Entrada"})

(def ^:private direction->sign
  {:expense "−"
   :income  "+"})

(defn amount
  "Returns an amount with the sign of its direction.
   - movement: what has a `:direction` and an `:amount-cents`"
  [movement]
  (str (direction->sign (:direction movement))
       " "
       (cents/display (:amount-cents movement))))

(def goal-kind->name
  "How each kind of goal is called."
  {:reserve    "Reserva"
   :purchase   "Compra"
   :debt       "Dívida"
   :investment "Investimento"})

(def goal-status->name
  "How each status of a goal is called."
  {:completed   "Concluída"
   :overdue     "Atrasada"
   :at-risk     "Em risco"
   :attention   "Atenção"
   :in-progress "Em andamento"})

(def origin->name
  "How each origin of a period is called."
  {:closed-month  "Mês fechado"
   :imported-file "Arquivo importado"})

(def budget-status->name
  "How each status of a budget is called."
  {:unlimited "Sem limite"
   :within    "Dentro do limite"
   :close     "Perto do limite"
   :over      "Acima do limite"})

(defn entry
  "Tells an entry from the others, for who does not see its line.
   - written: the entry"
  [written]
  (let [{:keys [description date amount-cents]} written]
    (str description
         ", "
         (calendar/display-day date)
         ", "
         (cents/display amount-cents))))
