(ns fintrack.route
  "The pages of the site and their addresses.")

(def ^:private table
  "Every page, in the order of the menu."
  [{:page :home
    :path "/"
    :name "Planilha"}
   {:page :commitments
    :path "/compromissos"
    :name "Compromissos"}
   {:page :simulation
    :path "/e-se"
    :name "E se?"}
   {:page :accounts
    :path "/contas"
    :name "Contas"}
   {:page :charts
    :path "/graficos"
    :name "Gráficos"}
   {:page :prices
    :path "/precos"
    :name "Preços"}
   {:page :goals
    :path "/metas"
    :name "Metas"}
   {:page :history
    :path "/historico"
    :name "Histórico"}
   {:page :journal
    :path "/alteracoes"
    :name "Alterações"}
   {:page :settings
    :path "/ajustes"
    :name "Ajustes"}])

(def pages
  "Every page, in the order of the menu."
  (mapv :page table))

(def ^:private page->route
  (into {} (map (juxt :page identity)) table))

(def ^:private path->page
  (into {} (map (juxt :path :page)) table))

(defn path-of
  "Returns the address of a page.
   - page: the page"
  [page]
  (:path (page->route page)))

(defn name-of
  "Returns how the menu calls a page.
   - page: the page"
  [page]
  (:name (page->route page)))

(defn page-at
  "Returns the page of an address, or nil when there is none.
   - path: the address"
  [path]
  (path->page path))

(defn link
  "Draws a link to a page.
   - page: the page
   - attributes: what else the link has
   - content: what is inside it"
  [page
   attributes
   &
   content]
  (into [:a (assoc attributes
                   :href (path-of page)
                   :on {:click [:route/follow (path-of page)]})]
        content))
