(ns fintrack.page.goals.contributions
  "The money that a person puts aside for a goal."
  (:require
   [fintrack.server.goals :as goals]
   [fintrack.state.query :as query]
   [fintrack.state.window :as window]
   [fintrack.ui.button :as button]
   [fintrack.ui.field :as field]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.ui.typed :as typed]
   [fintrack.ui.window :as form]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]))

(defn- deleting
  [goal-id {:keys [id amount-cents date]}]
  {:kind    :question
   :title   "Excluir aporte"
   :text    (str "Excluir o aporte de "
                 (cents/display amount-cents)
                 ", de "
                 (calendar/display-day date)
                 "? O valor sai do acumulado da meta.")
   :confirm words/delete
   :request (goals/removing-contribution goal-id id)})

(defn- delete-button
  [goal-id {:keys [amount-cents date]
            :as   contribution}]
  (button/view {:kind   :quiet
                :label  words/delete
                :named  (str "Excluir o aporte de "
                             (cents/display amount-cents)
                             ", "
                             (calendar/display-day date))
                :action [:window/open (deleting goal-id contribution)]}))

(defn- listed
  [goal-id found]
  (if (empty? found)
    (page/nothing "Nenhum aporte. O acumulado veio do valor digitado na meta.")
    (table/tall :id
                [(table/date (field/label-of :date)
                             (comp calendar/display-day :date))
                 (table/number (field/label-of :amount-cents)
                               (comp cents/display :amount-cents))
                 (table/actions #(delete-button goal-id %))]
                found)))

(defn- body
  [state {:keys [id goal]}]
  (let [goal-id (:id goal)]
    (page/joined
     (page/loaded (query/remote state [:contributions goal-id])
                  #(listed goal-id %))
     [:div.buttons {:replicant/key :buttons}
      (button/secondary words/close [:window/close id])])))

(defn- submit
  "The window names the contribution: trying again never counts the money
   twice."
  [state
   {:keys [id goal]
    :as   shown}
   written]
  (form/submit-checked state
                       shown
                       (typed/values written {:amount-cents typed/amount})
                       #(window/submit %1
                                       shown
                                       (goals/contributing (:id goal)
                                                           id
                                                           (:amount-cents
                                                            %2)))))

(def windows
  "The form of a contribution, and the list of the ones of a goal."
  {:contribution  {:title  (fn [_ {:keys [goal]}]
                             (str "Aportar em " (:name goal)))
                   :fields (fn [_ {:keys [goal]} refused]
                             (let [{:keys [monthly-cents]} goal]
                               (field/amount
                                (field/named :amount-cents refused)
                                (when (pos? monthly-cents)
                                  monthly-cents))))
                   :submit submit}
   :contributions {:title (fn [_ {:keys [goal]}]
                            (str "Aportes de " (:name goal)))
                   :needs (fn [_ {:keys [goal]}]
                            [[:contributions (:id goal)]])
                   :body  body}})
