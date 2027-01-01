(ns fintrack.frame
  "What is around every page: the logo, the menu, who is here, and what a person
   has to know about the whole screen."
  (:require
   [fintrack.program :as program]
   [fintrack.route :as route]
   [fintrack.state.query :as query]
   [fintrack.ui.button :as button]
   [fintrack.ui.page :as page]
   [fintrack.ui.window :as window]
   [fintrack.ui.words :as words]))

(def brand
  "The logo of BORBA is this text, and a dot in Electric Blue."
  "BORBA")

(def ^:private product "FinTrack")

(def ^:private sign-out-path
  "The login is in front of the site, and not in it."
  "/oauth2/sign_out")

(def ^:private not-found-title "Página não encontrada")

(defn title
  "Returns the title of the page for the browser.
   - state: the state"
  [state]
  (let [shown (route/page-at (:path state))]
    (str (if shown (route/name-of shown) not-found-title)
         " · "
         product)))

(defn- person
  "Whoever uses the site alone, without a login, has no e-mail."
  [{:keys [email shared]}]
  (when-not (contains? #{nil ""} email)
    [:div.person
     [:span email]
     (when shared
       [:span "Conta da família"])
     [:a
      {:href sign-out-path
       :on   {:click [:site/leave]}}
      "Sair"]]))

(defn- header
  [state]
  (let [current (route/page-at (:path state))]
    [:header.header
     (route/link :home {:class "brand"} brand [:span.brand-mark "."])
     (into [:nav.menu {:aria-label "Páginas"}]
           (map (fn [item]
                  (route/link item
                              {:class        "menu-item"
                               :aria-current (when (= item current)
                                               "page")}
                              (route/name-of item))))
           route/pages)
     (person (query/loaded state [:session]))]))

(defn- notice
  "Without a network, everything that failed has the same cause, which is not an
   error."
  [{:keys [offline?]
    :as   state}]
  (let [stale (query/stale-failure state)]
    (cond
      offline?
      [:div.notice {:role "status"}
       [:p
        (str "Sem internet. Dá para lançar: o FinTrack guarda neste aparelho e "
             "envia quando a rede voltar. O resto da tela pode estar "
             "desatualizado.")]
       (button/secondary words/retry [:outbox/send])]

      stale
      (page/failure-with-retry stale))))

(defn- not-found
  []
  (page/joined
   [:h1 not-found-title]
   [:p "O endereço não existe ou mudou."]
   (route/link :home {} "Voltar ao início")))

(defn view
  "Draws the whole screen.
   - state: the state"
  [state]
  (let [draw (:view (program/page-of state))]
    (page/joined
     (header state)
     [:main.main
      (notice state)
      [:div.joined {:replicant/key (:path state)}
       (if draw
         (draw state)
         (not-found))]
      (map #(window/view state program/windows %) (:windows state))])))
