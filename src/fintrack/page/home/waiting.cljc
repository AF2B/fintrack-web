(ns fintrack.page.home.waiting
  "The entries that wait for the network, and what the person can do about each
   one."
  (:require
   [fintrack.page.home.entry-form :as entry-form]
   [fintrack.ui.button :as button]
   [fintrack.ui.field :as field]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]))

(defn- discarding
  [{:keys [entry]
    :as   one}]
  {:kind    :question
   :title   "Descartar lançamento"
   :text    (str "Descartar "
                 (names/entry entry)
                 "? Ele está só neste aparelho e não volta.")
   :confirm "Descartar"
   :then    [:home/discard (:key one)]})

(defn- situation
  [cause]
  (if cause
    (words/explain-delivery cause)
    "Vai ser enviado quando a rede voltar."))

(defn- buttons
  "What is on its way cannot change."
  [sending? {:keys [entry]
             :as   one}]
  (map (fn [[label window]]
         (button/view {:kind      :quiet
                       :label     label
                       :about     (names/entry entry)
                       :disabled? sending?
                       :action    [:window/open window]}))
       [[words/edit (entry-form/kept one)]
        ["Descartar" (discarding one)]]))

(defn panel
  "Draws the panel. Shows nothing when nothing waits.
   - outbox: the entries that wait"
  [outbox]
  (let [{:keys [waiting refused sending?]} outbox]
    (when (seq waiting)
      [:div.waiting
       (page/panel
        {:title   "Esperando para enviar"
         :actions [(button/view {:kind      :secondary
                                 :label     "Enviar agora"
                                 :disabled? sending?
                                 :action    [:outbox/send-all]})]}
        [:p.explanation
         (str "Estes lançamentos estão só neste aparelho e ainda não entram "
              "nos totais.")]
        (table/stacked :key
                       [(table/heading (field/label-of :description)
                                       (comp :description :entry))
                        (table/date (field/label-of :date)
                                    (comp calendar/display-day :date :entry))
                        (table/number (field/label-of :amount-cents)
                                      (comp names/amount :entry))
                        (table/words "Situação"
                                     #(situation (get refused (:key %))))
                        (table/actions #(buttons sending? %))]
                       waiting))])))
