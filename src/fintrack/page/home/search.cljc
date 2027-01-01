(ns fintrack.page.home.search
  "The entries of every month that match a filter, which its window has."
  (:require
   [fintrack.part.found :as found]
   [fintrack.state.months :as months]
   [fintrack.state.query :as query]
   [fintrack.state.window :as window]
   [fintrack.ui.button :as button]
   [fintrack.ui.page :as page]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]))

(def ^:private title "Em todos os meses")

(defn- query-of
  [{:keys [looked-for]}]
  [:found (assoc looked-for :from nil :to nil)])

(defn- results
  [state
   id
   entries]
  (if (zero? (:count entries))
    (page/nothing "Nenhum lançamento em nenhum mês.")
    (found/view {:label      title
                 :categories (query/loaded state [:categories])
                 :open       [:search/open-month id]}
                entries)))

(defn- body
  [state {:keys [id]
          :as   shown}]
  (page/joined
   (page/loaded (query/remote state (query-of shown))
                #(results state id %))
   [:div.buttons {:replicant/key :buttons}
    (button/secondary words/close [:window/close id])]))

(def window
  "The description of the window."
  {:title title
   :wide? true
   :needs (fn [_ shown]
            [(query-of shown) [:categories]])
   :body  body})

(def handlers
  "What the window does for each action."
  {:search/open-month (fn [state id day]
                        (-> state
                            (window/close id)
                            (months/choose (calendar/month-of day))))})
