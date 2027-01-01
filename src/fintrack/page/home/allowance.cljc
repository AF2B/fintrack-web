(ns fintrack.page.home.allowance
  "One number: what a person can spend today. Touching it opens the whole
   account. Silent for who has no money recorded yet."
  (:require
   [fintrack.ui.field :as field]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]))

(defn- signed
  [change-cents]
  (names/amount {:direction    (if (pos? change-cents) :income :expense)
                 :amount-cents (abs change-cents)}))

(defn- name-of
  [{:keys [cause description]}]
  ;; No default: an unknown cause is a defect and must fail.
  (case cause
    :planned       description
    :statement-due (str "Fatura · " description)
    :card-transfer (str "Pagamento de cartão · " description)))

(defn- lines-of
  "The account, line by line. What the person has and what is put aside have no
   day."
  [{:keys [cash-cents reserved-cents movements]}]
  (concat [{:description "Dinheiro hoje, sem os cartões"
            :amount      (cents/display cash-cents)}]
          (when-not (zero? reserved-cents)
            [{:description "Guardar para as metas neste mês"
              :amount      (signed (- reserved-cents))}])
          (map (fn [{:keys [date change-cents recorded]
                     :as   movement}]
                 {:date        date
                  :description (name-of movement)
                  :pending?    (not recorded)
                  :amount      (signed change-cents)})
               movements)))

(defn- account
  "Two lines can be equal: only the place tells them apart."
  [known]
  (table/scrolling :place
                   [(table/date (field/label-of :date)
                                #(some-> (:date %) calendar/display-day))
                    (table/words (field/label-of :description)
                                 (fn [{:keys [description pending?]}]
                                   (list description
                                         (when pending?
                                           (page/detail
                                            "Recorrente ainda não lançado")))))
                    (table/number (field/label-of :amount-cents) :amount)]
                   (map-indexed #(assoc %2 :place %1) (lines-of known))))

(defn- horizon
  [{:keys [until income]}]
  (let [day (calendar/display-day until)]
    (if-let [{:keys [description amount-cents]} income]
      (str "Conta tudo o que vence até "
           day
           ", véspera de "
           description
           " ("
           (cents/display amount-cents)
           ").")
      (str "Conta tudo o que vence até "
           day
           ". Nenhum recebimento previsto até lá."))))

(defn- content
  [{:keys [amount-cents missing-cents tightest-day late]
    :as   known}]
  (let [tightest (calendar/display-day tightest-day)]
    (list
     [:details.allowance
      [:summary.allowance-number
       [:span.allowance-amount (cents/display amount-cents)]
       [:span.allowance-open "Ver a conta"]]
      (account known)
      [:p.allowance-note
       (str "O dia mais apertado é "
            tightest
            ": o valor é o que sobra nele.")]]
     (when (pos? missing-cents)
       [:p.allowance-missing
        (str "Faltam "
             (cents/display missing-cents)
             " em "
             tightest
             ", mesmo sem gastar mais nada.")])
     [:p.allowance-note (horizon known)]
     (map (fn [{:keys [description date]}]
            [:p.allowance-note
             (str description
                  ", de "
                  (calendar/display-day date)
                  ", ainda não foi lançado e ficou de fora.")])
          late))))

(defn panel
  "Draws the panel.
   - remote: what can be spent, in its situation"
  [remote]
  (let [{:keys [cash-cents movements]
         :as   known} (:value remote)]
    (when (or (nil? known)
              (not (zero? cash-cents))
              (seq movements))
      (page/panel {:title "Quanto posso gastar hoje"}
                  (page/loaded remote content)))))
