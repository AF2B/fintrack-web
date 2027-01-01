(ns fintrack.page.simulation
  "Tries out decisions before taking them, and shows what they do to the months
   ahead."
  (:require
   [fintrack.page.simulation.forms :as forms]
   [fintrack.page.simulation.result :as result]
   [fintrack.state.decisions :as decisions]
   [fintrack.state.effect :as effect]
   [fintrack.state.query :as query]
   [fintrack.ui.button :as button]
   [fintrack.ui.chart :as chart]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]))

(defn- simulation-query
  [state]
  [:simulation (decisions/scenario (:decisions state) (effect/today state))])

(defn- needs
  [state]
  [(simulation-query state) [:accounts] [:recurring] [:plans] [:goals]])

(defn- follow
  [state]
  (query/keep-last state :simulation nil (simulation-query state)))

;; The decisions.

(defn- kind-button
  "A kind that depends on what is still on its way waits for it."
  [state
   label
   kind
   shown]
  (button/view {:kind      :secondary
                :label     label
                :disabled? (or (nil? shown)
                               (decisions/full? (:decisions state) kind))
                :action    [:window/open shown]}))

(defn- notice
  [title text]
  {:kind  :notice
   :title title
   :text  text})

(defn- changing-recurring
  [state]
  (when-let [known (query/loaded state [:recurring])]
    (if (empty? known)
      (notice forms/recurring-title "Nenhum recorrente em Compromissos.")
      {:kind :decide-recurring})))

(defn- settling
  [state]
  (when-let [{:keys [plans]} (query/loaded state [:plans])]
    (if (empty? plans)
      (notice forms/settlement-title "Nenhum parcelamento em aberto.")
      {:kind :decide-settlement})))

(defn- purchase-text
  [{:keys [amount-cents installments date]}]
  (let [day (calendar/display-day date)]
    (if (= 1 installments)
      (str (cents/display amount-cents) " em " day)
      (str (cents/display amount-cents) " em " installments "x desde " day))))

(defn- monthly-text
  [{:keys [from until]
    :as   change}]
  (let [amount (names/amount change)
        start  (calendar/display-month from)]
    (if until
      (str amount
           " por mês, de "
           start
           " até "
           (calendar/display-month until))
      (str amount " por mês desde " start))))

(defn- recurring-text
  [{:keys [amount-cents from]}]
  (let [start (calendar/display-month from)]
    (if (zero? amount-cents)
      (str "Acaba em " start)
      (str "Passa a " (cents/display amount-cents) " desde " start))))

(defn describe
  "Says a decision in a few words.
   - change: what it changes"
  [change]
  ;; No default: an unknown kind is a defect and must fail.
  (case (:kind change)
    :purchase   (purchase-text change)
    :monthly    (monthly-text change)
    :recurring  (recurring-text change)
    :settlement (str "Quitar hoje por "
                     (cents/display (:amount-cents change)))))

(def problem->text
  "What is wrong with a decision that does not count."
  {:refused-now "Não vale mais. Tire para ver o resultado."
   :too-late    "Começa depois do período: não muda o resultado."})

(defn- change-line
  [{:keys [number label change problem]}]
  [:li {:replicant/key number}
   [:strong label]
   [:span.change-effect (describe change)]
   (when problem
     [:span.change-problem (problem->text problem)])
   (button/view {:kind   :quiet
                 :label  "Tirar"
                 :named  (str "Tirar " label)
                 :action [:simulation/remove number]})])

(defn- changes-panel
  [state remote]
  (let [refused (set (get-in remote [:failure :fields]))
        listed  (decisions/listed (:decisions state)
                                  (effect/today state)
                                  refused)]
    (page/panel
     {:title   "O que mudaria"
      :actions [(when (seq listed)
                  (button/quiet "Limpar tudo" nil [:simulation/clear]))]}
     [:p.explanation
      "Teste uma decisão antes de tomar. Nada aqui é lançado na planilha."]
     [:div.change-kinds
      (kind-button state
                   forms/purchase-title
                   :purchase
                   {:kind :decide-purchase})
      (kind-button state
                   forms/monthly-title
                   :monthly
                   {:kind :decide-monthly})
      (kind-button state
                   forms/recurring-title
                   :recurring
                   (changing-recurring state))
      (kind-button state
                   forms/settlement-title
                   :settlement
                   (settling state))]
     (if (empty? listed)
       [:p
        (str "Nenhuma mudança ainda. O resultado abaixo é o que já está a "
             "caminho.")]
       (into [:ul.changes] (map change-line) listed)))))

;; What they do.

(defn- result-panels
  [state {:keys [living-cents changed cards]
          :as   found}]
  (let [changed? (boolean (seq (get-in state [:decisions :made])))]
    (list
     (page/panel
      {:title "Resultado"}
      (result/comparison changed? found)
      (result/goals-note (:average-cents changed)
                         (query/loaded state [:goals]))
      [:div.result-note
       (str "Conta também "
            (cents/display living-cents)
            " por mês de gasto do dia a dia. ")
       (button/quiet "Mudar"
                     nil
                     [:window/open {:kind         :decide-living
                                    :living-cents living-cents}])]
      (chart/view state :simulation (result/line changed? found)))
     (result/cards-panel cards))))

(defn- period-picker
  [state]
  (page/picker {:id      "picker-period"
                :label   "Período"
                :chosen  (str (get-in state [:decisions :months]))
                :choices (map (fn [months]
                                {:value (str months)
                                 :label (str months " meses")})
                              decisions/months-choices)
                :action  [:simulation/look-ahead]}))

(defn- view
  [state]
  (let [remote (query/remote-or-last state
                                     :simulation
                                     nil
                                     (simulation-query state))]
    (list
     (page/heading "E se?" (period-picker state))
     (changes-panel state remote)
     (page/loaded remote #(result-panels state %)))))

(def page
  "The description of the page."
  {:needs  needs
   :follow follow
   :view   view})

(def windows
  "The windows of the page."
  forms/windows)

(def handlers
  "What the page does for each action."
  {:simulation/look-ahead (fn [state written]
                            (assoc-in state
                                      [:decisions :months]
                                      (parse-long written)))
   :simulation/remove     #(update %1
                                   :decisions
                                   decisions/without-change
                                   %2)
   :simulation/clear      #(assoc-in % [:decisions :made] [])})
