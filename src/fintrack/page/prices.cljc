(ns fintrack.page.prices
  "What the coupons tell about the prices of what a person buys."
  (:require
   [fintrack.page.prices.shopping :as shopping-panel]
   [fintrack.part.coupon :as coupon]
   [fintrack.state.query :as query]
   [fintrack.state.shopping :as shopping]
   [fintrack.ui.button :as button]
   [fintrack.ui.figures :as figures]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]
   [fintrack.value.share :as share]))

(def ^:private heaviest-shown
  "As many as a person can act on."
  5)

(defn- inflation-query
  "Without the official index, a person still sees their own inflation."
  [state]
  (let [{:keys [phase value]} (query/remote state [:official-inflation])]
    ;; No default: an unknown phase is a defect and must fail.
    (case phase
      :loading nil
      :failed  [:inflation []]
      :loaded  [:inflation value])))

(defn- shopping-query
  [state]
  (let [known (shopping/shopping-list state)]
    (when (seq (:items known))
      [:shopping known])))

(defn- needs
  [state]
  (into [[:categories] [:official-inflation] [:prices] [:session]]
        (filter some?)
        [(inflation-query state) (shopping-query state)]))

(defn- follow
  [state]
  (let [wanted (shopping-query state)]
    (cond-> state
      wanted (query/keep-last :shopping (shopping/owner state) wanted))))

;; How much more the same purchase costs.

(defn- official-note
  [{:keys [official]}]
  (if-let [{:keys [amount-cents until]} official]
    (str "Pelo IPCA, contado até "
         (calendar/display-month until)
         ", ela custaria "
         (cents/display amount-cents)
         ".")
    "O IPCA não está disponível agora."))

(defn- price-on
  [{:keys [amount-cents date]}]
  (list (cents/display amount-cents)
        (page/detail (calendar/display-day date))))

(defn- product-key
  [{:keys [description unit]}]
  [description unit])

(defn- heaviest
  "Who is to blame, when somebody is."
  [products]
  (when (seq products)
    (list
     [:h3.inflation-heaviest "O que mais pesou"]
     (table/stacked
      product-key
      [(table/words "Produto" :description)
       (table/number "Primeiro preço" (comp price-on :first))
       (table/number "Último preço" (comp price-on :latest))
       (table/number "Variação" (comp share/display-change :change-bp))
       (table/number "Peso na cesta"
                     #(str "+ " (cents/display (:increase-cents %))))]
      (take heaviest-shown products)))))

(defn- inflation-parts
  [{:keys [needed needed-days basket products]
    :as   inflation}]
  (let [howmany                              (:count inflation)
        {:keys [before-cents now-cents
                change-bp official]} basket]
    (if (nil? basket)
      (page/nothing
       (str "Ainda não dá para calcular. Faltam compras repetidas: "
            howmany
            " de "
            needed
            " produtos comprados de novo depois de pelo menos "
            needed-days
            " dias."))
      (list
       (figures/row "Sua inflação"
                    ["Sua variação" (share/display-change change-bp)]
                    ["IPCA no mesmo período"
                     (if official
                       (share/display-change (:change-bp official))
                       words/nothing)]
                    ["Custava" (cents/display before-cents)]
                    ["Custa hoje" (cents/display now-cents)])
       [:p.inflation-note
        (str "A mesma cesta, com os "
             howmany
             " produtos que você comprou de novo nos últimos 12 meses. "
             (official-note basket))]
       (heaviest (filter (comp pos? :increase-cents) products))))))

;; Every product.

(defn- product-table
  [products]
  (table/stacked
   product-key
   [(table/words "Produto"
                 (fn [{:keys [description unit]}]
                   (list (str description " ")
                         [:span.table-muted unit])))
    (table/number "Compras" (comp str :days))
    (table/number "Primeiro preço" (comp price-on :first))
    (table/number "Último preço" (comp price-on :latest))
    (table/number "Variação" (comp share/display-change :change-bp))
    (table/words "Mais barato em"
                 (fn [{:keys [cheapest]}]
                   (list [:span (:store cheapest)]
                         (page/detail
                          (cents/display (:amount-cents cheapest))))))
    (table/actions #(button/quiet "Pôr na lista"
                                  (:description %)
                                  [:window/open (shopping-panel/adding %)]))]
   products))

(defn- answer-of
  [state]
  (if-let [wanted (shopping-query state)]
    (query/remote-or-last state :shopping (shopping/owner state) wanted)
    query/loading))

(defn- parts
  [state {:keys [products]}]
  (if (empty? products)
    (page/nothing
     "Nenhum cupom ainda. Leia o QR code de uma compra para começar.")
    (list
     (shopping-panel/panel (shopping/shopping-list state) (answer-of state))
     (page/panel {:title "Sua inflação"}
                 (page/loaded (if-let [wanted (inflation-query state)]
                                (query/remote state wanted)
                                query/loading)
                              inflation-parts))
     (page/panel {:title "Produtos"} (product-table products)))))

(defn- view
  [state]
  (list
   (page/heading "Preços"
                 (button/secondary coupon/title
                                   [:window/open {:kind :coupon-read}]))
   (page/loaded (query/remote state [:prices]) #(parts state %))))

(def page
  "The description of the page."
  {:needs  needs
   :follow follow
   :view   view})

(def windows
  "The windows of the page."
  (merge coupon/windows shopping-panel/windows))
