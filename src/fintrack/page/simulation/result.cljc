(ns fintrack.page.simulation.result
  "What the decisions change in the months ahead."
  (:require
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]))

(def ^:private now-label "Como está")

(def ^:private changed-label "Com as mudanças")

(def ^:private measures
  [{:label   "Sobra por mês"
    :written (comp cents/display :average-cents)}
   {:label   "Menor saldo"
    :written (comp cents/display :lowest-cents)}
   {:label   "Saldo no fim"
    :written #(some-> (:months %) peek :accumulated-cents cents/display)}
   {:label   "Fica no vermelho em"
    :written #(if-let [month (:negative-month %)]
                (calendar/display-month month)
                "Nunca")}])

(defn comparison
  "Draws the numbers of now beside the ones after the decisions.
   - changed?: whether there is any decision
   - found: what the services simulated"
  [changed? found]
  (let [{:keys [current changed]} found]
    (table/stacked :label
                   [(table/heading "O que olhar" :label)
                    (table/number now-label #((:written %) current))
                    (when changed?
                      (table/number changed-label #((:written %) changed)))]
                   measures)))

(defn goals-note
  "Says whether what is left of a month pays for the goals.
   - average-cents: what is left
   - goals: the goals, or nil"
  [average-cents goals]
  (let [monthly (get-in goals [:summary :monthly-cents] 0)]
    (when-not (zero? monthly)
      [:p.result-note
       (str "Suas metas pedem " (cents/display monthly) " por mês. ")
       [:strong
        (if (<= monthly average-cents)
          "A sobra cobre esse valor."
          "A sobra não cobre esse valor: as metas atrasam.")]])))

(defn line
  "Returns how each month ends, over how it would end without the decisions.
   - changed?: whether there is any decision
   - found: what the services simulated"
  [changed? found]
  (let [{:keys [current changed]} found]
    (cond-> {:label  (if changed? changed-label "Saldo no fim do mês")
             :moment "Período"
             :points (vec
                      (map-indexed
                       (fn [position {:keys [month accumulated-cents]}]
                         {:position     position
                          :amount-cents accumulated-cents
                          :label        (calendar/display-short-month month)})
                       (:months changed)))}
      changed? (assoc :before {:label   now-label
                               :amounts (mapv :accumulated-cents
                                              (:months current))}))))

(defn cards-panel
  "Draws the statements that the decisions make larger.
   - cards: the statements"
  [cards]
  (when (seq cards)
    (page/panel {:title "Faturas que crescem"}
                (table/stacked
                 (juxt :account :due-on)
                 [(table/heading "Cartão" :name)
                  (table/text "Vencimento"
                              (comp calendar/display-day :due-on))
                  (table/number now-label (comp cents/display :current-cents))
                  (table/number changed-label
                                (comp cents/display :changed-cents))]
                 cards))))
