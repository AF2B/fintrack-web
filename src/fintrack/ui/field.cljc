(ns fintrack.ui.field
  "Fields of a form: a label, a control, and what is wrong with the value.

   The browser keeps what a person types: drawing a field again never changes
   it, and the values are read when the form is sent. That is why a field starts
   with an attribute, `:default-value`, and not with the property, which would
   undo what was typed.

   The settings of a field are a map of the `:field`, of its `:label`, of a
   `:note` about the value, whose place a problem takes, of whether it is
   `:required?`, and of the codes of the fields that were `:refused`, here or by
   the services."
  (:require
   [fintrack.ui.names :as names]
   [fintrack.ui.typed :as typed]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]))

(def ^:private usual-problem "Confira este campo.")

(def ^:private amount-problem
  "Digite um valor de 0,01 até 1 bilhão, como 1.234,56.")

(def ^:private future-problem "Escolha o mês atual ou um futuro.")

(def ^:private field->words
  "The label of each field and, when it is not the usual one, what to type
   instead of a value that was refused."
  {:description     ["Descrição"]
   :category        ["Categoria"]
   :direction       ["Tipo"]
   :amount-cents    ["Valor" amount-problem]
   :date            ["Data"]
   :note            ["Nota"]
   :installments    ["Parcelas"]
   :day             ["Dia do mês"]
   :limit-cents     ["Limite do mês" "Digite um valor, como 1.234,56."]
   :label           ["Nome"]
   :name            ["Nome"]
   :kind            ["Tipo"]
   :target-cents    ["Valor alvo" amount-problem]
   :saved-cents     ["Acumulado" "Digite um valor até o alvo."]
   :monthly-cents   ["Aporte mensal"
                     "Digite um valor até o que o prazo pede."]
   :deadline        ["Prazo" future-problem]
   :icon            ["Ícone"]
   :account         ["Conta"]
   :initial-cents   ["Valor inicial"
                     "Digite um valor, como 1.234,56 ou -1.234,56."]
   :closing-day     ["Dia do fechamento"]
   :due-day         ["Dia do vencimento"]
   :from            ["De"]
   :to              ["Para" "Escolha uma conta diferente da primeira."]
   :first-month     ["A partir de" future-problem]
   :last-month      ["Último mês"
                     "Escolha o primeiro mês ou um depois dele."]
   :recurring       ["Recorrente"]
   :plan            ["Parcelamento"]
   :link            ["Link do QR code"]
   :transaction     ["Lançamento"]
   :product         ["Produto"]
   :quantity-e4     ["Quantidade" "Digite uma quantidade, como 2 ou 0,5."]
   :trip-cost-cents ["Custo de cada ida" "Digite um valor, como 10,00."]})

(def ^:private month-pattern "\\d{4}-(0[1-9]|1[0-2])")

(defn label-of
  "Returns the usual label of a field.
   - field: the field"
  [field]
  (first (field->words field)))

(defn named
  "Returns the settings of a field that has to be filled in, with its usual
   label.
   - field: the field
   - refused: the codes of the refused fields"
  [field refused]
  {:field     field
   :label     (label-of field)
   :required? true
   :refused   refused})

(defn identifier
  "Returns what names the control of a field in the page.
   - field: the field"
  [field]
  (str "field-" (typed/code-of field)))

(defn- refused?
  [{:keys [field refused]}]
  (contains? (set refused) (typed/code-of field)))

(defn- explanation
  [{:keys [field note]
    :as   settings}]
  (if (refused? settings)
    (get (field->words field) 1 usual-problem)
    note))

(defn- frame
  [{:keys [field label]
    :as   settings}
   control]
  (let [explained (explanation settings)]
    [:div.form-field
     [:label {:for (identifier field)} label]
     control
     (when explained
       [:span
        {:id    (str (identifier field) "-note")
         :class (if (refused? settings) "form-problem" "form-note")}
        explained])]))

(defn- described
  [{:keys [field]
    :as   settings}]
  {:id               (identifier field)
   :name             (typed/code-of field)
   :aria-invalid     (str (refused? settings))
   :aria-describedby (when (explanation settings)
                       (str (identifier field) "-note"))})

(defn input
  "Draws a field with any control that receives a text.
   - settings: the settings of the field
   - attributes: what else the control has"
  [settings attributes]
  (frame settings
         [:input (merge {:type     "text"
                         :required (:required? settings)}
                        (described settings)
                        attributes)]))

(defn text
  "Draws a field for a text.
   - settings: the settings of the field
   - initial: what it starts with, or nil
   - limit: the most characters that it accepts"
  [settings
   initial
   limit]
  (input settings
         {:default-value initial
          :maxlength     (str limit)}))

(defn amount
  "Draws a field for an amount of money.
   - settings: the settings of the field
   - initial-cents: what it starts with, or nil"
  [settings initial-cents]
  (input settings
         {:inputmode     "decimal"
          :autocomplete  "off"
          :placeholder   "Ex.: 1.234,56"
          :default-value (some-> initial-cents cents/write)}))

(defn number
  "Draws a field for a whole number.
   - settings: the settings of the field
   - limits: what it starts with, `:initial`, its `:min` and its `:max`"
  [settings limits]
  (input settings
         {:type          "number"
          :min           (str (:min limits))
          :max           (str (:max limits))
          :default-value (some-> (:initial limits) str)}))

(defn day
  "Draws a field for a day.
   - settings: the settings of the field
   - initial: what it starts with, or nil"
  [settings initial]
  (input settings
         {:type          "date"
          :default-value initial}))

(defn month
  "Draws a field for a month of a year. A browser without one shows a text
   field, with a hint.
   - settings: the settings of the field
   - initial: what it starts with, or nil"
  [settings initial]
  (input settings
         {:type          "month"
          :pattern       month-pattern
          :placeholder   "AAAA-MM"
          :default-value initial}))

(defn- select
  [settings
   attributes
   options]
  (frame settings
         (into [:select (merge (described settings) attributes)] options)))

(defn choice
  "Draws a choice among options. The browser keeps it from then on.
   - settings: the settings of the field
   - initial: the value of the first choice
   - choices: each option, with its `:value` and its `:label`"
  [settings
   initial
   choices]
  (select settings
          {}
          (map (fn [{:keys [value label]}]
                 [:option
                  {:value            value
                   :default-selected (= value initial)}
                  label])
               choices)))

(defn followed-choice
  "Draws a choice that the state keeps.
   - settings: the settings of the field
   - chosen: the value of the choice of now
   - action: what each choice does, which receives its value
   - choices: each option, with its `:value` and its `:label`"
  [settings
   chosen
   action
   choices]
  (select settings
          {:on {:change (conj action :event/value)}}
          (map (fn [{:keys [value label]}]
                 [:option
                  {:value    value
                   :selected (= value chosen)}
                  label])
               choices)))

(defn account-choices
  "Returns the accounts as options.
   - current: the one in use, or nil
   - accounts: the accounts"
  [current accounts]
  (map (fn [account]
         {:value (:id account)
          :label (names/option account (:name account))})
       (names/selectable current accounts)))

(defn account
  "Draws the account of an item. Who has none never sees the field, and saving
   before the accounts arrive does not take the item out of its own.
   - refused: the codes of the refused fields
   - accounts: the accounts, or nil
   - initial: the account that it starts with, or nil"
  [refused
   accounts
   initial]
  (let [choices (account-choices initial accounts)]
    (if (empty? choices)
      [:input
       {:type          "hidden"
        :name          (typed/code-of :account)
        :default-value (or initial "")}]
      (choice (named :account refused)
              (or initial "")
              (cons {:value ""
                     :label "Sem conta"}
                    choices)))))

(defn first-day-of
  "Returns the day where something new of a month starts: today, in the current
   one.
   - today: the day of today
   - shown: the month"
  [today shown]
  (if (= shown (calendar/month-of today))
    today
    (calendar/first-day shown)))
