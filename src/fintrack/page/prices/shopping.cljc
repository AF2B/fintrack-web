(ns fintrack.page.prices.shopping
  "The shopping list, and where it costs less."
  (:require
   [clojure.string :as str]
   [fintrack.state.query :as query]
   [fintrack.state.shopping :as shopping]
   [fintrack.state.window :as window]
   [fintrack.ui.button :as button]
   [fintrack.ui.field :as field]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.ui.typed :as typed]
   [fintrack.ui.window :as form]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]
   [fintrack.value.quantity :as quantity]))

(def ^:private add-title "Adicionar item")

(def ^:private trip-cost-title "Mudar o custo")

(def ^:private quantity-limit 11)

(defn- name-of
  [{:keys [description unit]}]
  (str description " · " unit))

(defn- amount-of
  "How much of an item, such as `2 UN`."
  [{:keys [quantity-e4 unit]}]
  (str (quantity/display quantity-e4) " " unit))

;; Where it costs less.

(defn- note
  [text]
  [:p.inflation-note text])

(defn- described
  [items]
  (str/join ", " (map :description items)))

(defn- line-table
  [lines]
  (table/stacked
   name-of
   [(table/words (field/label-of :product)
                 #(list (:description %)
                        (page/detail (amount-of %))))
    (table/words "Loja" (comp :store :price))
    (table/number (field/label-of :amount-cents)
                  (fn [{:keys [price]}]
                    (list (cents/display (:amount-cents price))
                          (page/detail (calendar/display-day (:date price))))))
    (table/number "Total" (comp cents/display :cost-cents))]
   lines))

(defn- best-plan
  [{:keys [stores lines missing goods-cents trips-cents total-cents]}]
  (let [trips (count stores)]
    (page/joined
     [:p.shopping-best
      (str "Mais barato em "
           (str/join " e " stores)
           ": "
           (cents/display total-cents))]
     (note (str (cents/display goods-cents)
                " de produtos e "
                (cents/display trips-cents)
                " de "
                (if (= 1 trips)
                  "uma ida."
                  (str trips " idas."))))
     (line-table lines)
     (when (seq missing)
       (note (str "Nessas compras não tinha: " (described missing) "."))))))

(defn- answer
  [{:keys [plans unknown]}]
  (let [[best other] plans]
    (list
     (when best
       (best-plan best))
     (when other
       (note (str "Indo só a "
                  (str/join " e " (:stores other))
                  ", sai por "
                  (cents/display (:total-cents other))
                  ".")))
     (when (seq unknown)
       (note (str "Sem preço nos últimos 12 meses: "
                  (described unknown)
                  "."))))))

;; The list.

(defn adding
  "Returns the window that puts a product in the list.
   - product: the product, or nil for the person to choose"
  [product]
  {:kind    :item
   :product product})

(defn- item-line
  [{:keys [description]
    :as   item}]
  [:li {:replicant/key (name-of item)}
   [:strong description]
   [:span.change-effect (amount-of item)]
   (button/quiet "Tirar" description [:shopping/remove-item item])])

(defn- listed
  [{:keys [items trip-cost-cents]} remote]
  (list
   (into [:ul.changes] (map item-line) items)
   [:div.result-note
    (str "Custo de cada ida: " (cents/display trip-cost-cents) ". ")
    (button/quiet trip-cost-title nil [:window/open {:kind :trip-cost}])]
   (page/loaded remote answer)))

(defn panel
  "Draws the list and where it costs less.
   - known: the list
   - remote: the answer of the services, in its situation"
  [known remote]
  (let [empty-list? (empty? (:items known))]
    (page/panel
     {:title   "Lista de compras"
      :actions [(when-not empty-list?
                  (button/quiet "Limpar a lista" nil [:shopping/clear]))
                (button/view {:kind      :secondary
                              :label     add-title
                              :disabled? (shopping/full? known)
                              :action    [:window/open (adding nil)]})]}
     (if empty-list?
       [:p.explanation
        (str "Monte a lista e veja em qual loja ela saiu mais barata nas suas "
             "últimas compras.")]
       (listed known remote)))))

(defn- products-of
  [state]
  (:products (query/loaded state [:prices])))

(defn- item-fields
  [state
   {:keys [product]}
   refused]
  (list
   (field/choice (field/named :product refused)
                 (some-> product name-of)
                 (map (fn [known]
                        {:value (name-of known)
                         :label (name-of known)})
                      (products-of state)))
   (field/input (field/named :quantity-e4 refused)
                {:default-value "1"
                 :maxlength     (str quantity-limit)})))

(defn- submit-item
  [state
   {:keys [id]
    :as   shown}
   written]
  (let [code->product (into {}
                            (map (juxt name-of identity))
                            (products-of state))]
    (form/submit-checked
     state
     shown
     (typed/values written
                   {:product     #(get code->product % typed/wrong)
                    :quantity-e4 typed/amount-of-product})
     (fn [checked {:keys [product quantity-e4]}]
       (-> checked
           (shopping/change shopping/with-item
                            {:description (:description product)
                             :unit        (:unit product)
                             :quantity-e4 quantity-e4})
           (window/close id))))))

(defn- submit-trip-cost
  [state
   {:keys [id]
    :as   shown}
   written]
  (form/submit-checked
   state
   shown
   (typed/values written {:trip-cost-cents typed/amount-or-zero})
   #(-> %1
        (shopping/change assoc :trip-cost-cents (:trip-cost-cents %2))
        (window/close id))))

(def windows
  "The forms of an item and of what going to a store costs."
  {:item      {:title   add-title
               :confirm add-title
               :needs   (constantly [[:prices]])
               :fields  item-fields
               :submit  submit-item}
   :trip-cost {:title  trip-cost-title
               :fields (fn [state _ refused]
                         (field/amount
                          (assoc (field/named :trip-cost-cents refused)
                                 :required? false
                                 :note (str "Combustível, ônibus ou o seu "
                                            "tempo. Uma segunda loja só vale "
                                            "se pagar esse valor."))
                          (:trip-cost-cents (shopping/shopping-list state))))
               :submit submit-trip-cost}})
