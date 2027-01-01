(ns fintrack.page.goals.goal-list
  "The goals, each one with how far it is and what it still needs."
  (:require
   [fintrack.server.goals :as goals]
   [fintrack.state.window :as window]
   [fintrack.ui.button :as button]
   [fintrack.ui.field :as field]
   [fintrack.ui.figures :as figures]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.ui.typed :as typed]
   [fintrack.ui.window :as form]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]
   [fintrack.value.share :as share]))

(def ^:private name-limit 100)

(defn changing
  "Returns the window of a goal.
   - goal: the goal, or nil for a new one"
  [goal]
  {:kind :goal
   :goal goal})

(defn- totals
  [{:keys [saved-cents
           target-cents
           remaining-cents
           monthly-cents
           completed
           at-risk]
    :as   summary}]
  (figures/row "Total das metas"
               ["Acumulado" (cents/display saved-cents)]
               ["Alvo total" (cents/display target-cents)]
               ["Restante" (cents/display remaining-cents)]
               ["Aporte mensal" (cents/display monthly-cents)]
               ["Concluídas" (str completed " de " (:count summary))]
               ["Em risco" (str at-risk)]))

(defn- plan
  "What the goal still needs, and when it will be done."
  [{:keys [remaining-cents
           monthly-cents
           deadline
           required-monthly-cents
           projected-month]}]
  (into [:dl.goal-plan]
        (keep (fn [[label value]]
                (when value
                  [:div [:dt label] [:dd value]])))
        [["Restante" (cents/display remaining-cents)]
         ["Aporte mensal" (cents/display monthly-cents)]
         ["Prazo" (if deadline
                    (calendar/display-month deadline)
                    "Sem prazo")]
         ["Aporte necessário" (when deadline
                                (cents/display required-monthly-cents))]
         ["Conclusão prevista" (if projected-month
                                 (calendar/display-month projected-month)
                                 "Indefinida")]]))

(defn- deleting
  [{:keys [id]
    :as   goal}]
  {:kind    :question
   :title   "Excluir meta"
   :text    (str "Excluir “"
                 (:name goal)
                 "” e os seus aportes? Não dá para desfazer.")
   :confirm words/delete
   :request (goals/removing id)})

(defn- buttons
  [goal completed?]
  (let [called (:name goal)]
    [:div.goal-actions
     (when-not completed?
       (button/view {:kind   :secondary
                     :label  "Aportar"
                     :named  (str "Aportar " called)
                     :action [:window/open {:kind :contribution
                                            :goal goal}]}))
     (button/view {:kind   :quiet
                   :label  "Aportes"
                   :named  (str "Aportes de " called)
                   :action [:window/open {:kind :contributions
                                          :goal goal}]})
     (button/quiet words/edit called [:window/open (changing goal)])
     (button/quiet words/delete called [:window/open (deleting goal)])]))

(defn- card
  [{:keys [id kind status saved-cents target-cents progress-bp]
    :as   goal}]
  (let [completed? (= :completed status)]
    [:li {:replicant/key id}
     [:article.goal {:aria-label (:name goal)}
      [:div.goal-header
       [:h3 (:name goal)]
       [:span.goal-status {:data-status (goals/status->code status)}
        (names/goal-status->name status)]]
      [:p.goal-kind (names/goal-kind->name kind)]
      (figures/bars nil
                    [{:id       id
                      :label    (str (cents/display saved-cents)
                                     " de "
                                     (cents/display target-cents))
                      :value    (share/display progress-bp)
                      :share-bp progress-bp}])
      (when-not completed?
        (plan goal))
      (buttons goal completed?)]]))

(defn view
  "Draws the goals.
   - found: every goal, and what they add up to"
  [found]
  (if (empty? (:goals found))
    (page/nothing "Nenhuma meta criada.")
    [:div.stack
     (totals (:summary found))
     (into [:ul.goal-list] (map card) (:goals found))]))

(defn- optional
  [field-name refused]
  (assoc (field/named field-name refused) :required? false))

(defn- fields
  [_
   {:keys [goal]}
   refused]
  (let [{:keys [kind target-cents saved-cents monthly-cents deadline]} goal]
    (list
     (field/text (field/named :name refused) (:name goal) name-limit)
     (field/choice (field/named :kind refused)
                   (goals/kind->code (or kind (first goals/kinds)))
                   (map (fn [known]
                          {:value (goals/kind->code known)
                           :label (names/goal-kind->name known)})
                        goals/kinds))
     (field/amount (field/named :target-cents refused) target-cents)
     (field/amount (optional :saved-cents refused) saved-cents)
     (field/amount (optional :monthly-cents refused) monthly-cents)
     (field/month (optional :deadline refused) deadline))))

(def ^:private readers
  {:name          typed/text
   :kind          (typed/one-of goals/kind->code)
   :target-cents  typed/amount
   :saved-cents   typed/amount-or-zero
   :monthly-cents typed/amount-or-zero
   :deadline      typed/optional-month})

(defn- submit
  [state
   {:keys [id goal]
    :as   shown}
   written]
  (form/submit-checked state
                       shown
                       (typed/values written readers)
                       #(window/submit %1
                                       shown
                                       (if goal
                                         (goals/updating (:id goal)
                                                         (:saved-cents goal)
                                                         %2)
                                         (goals/creating id %2)))))

(def windows
  "The form of a goal."
  {:goal {:title  (fn [_ {:keys [goal]}]
                    (if goal "Editar meta" "Nova meta"))
          :fields fields
          :submit submit}})
