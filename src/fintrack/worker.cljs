(ns fintrack.worker
  "Keeps the files of the site in the browser, so that it opens without a
   network. What the services say never comes here: it belongs to a person.

   It uses only what the browser already has, with `identical?` in the place of
   `=`: the collections of the language would make it seventy times larger.")

(def ^:private page "/")

(def ^:private prefix "site-")

(def ^:private elsewhere
  "The gateway and the login are not the site."
  #"^/(api|oauth2)/.*")

(defn- site
  "What the build writes before this file: the `version` of the site, and the
   `files` that it needs to open."
  []
  js/SITE)

(defn- place
  []
  (.concat prefix (.-version ^js (site))))

(defn- keep-site
  []
  (-> (js/caches.open (place))
      (.then #(.addAll ^js/Cache % (.concat #js [page] (.-files ^js (site)))))))

(defn- forget-old-sites
  []
  (let [current (place)]
    (-> (js/caches.keys)
        (.then (fn [places]
                 (js/Promise.all
                  (.map (.filter places
                                 #(and (.startsWith % prefix)
                                       (not (identical? current %))))
                        #(js/caches.delete %))))))))

(defn- kept
  [address]
  (-> (js/caches.open (place))
      (.then #(.match ^js/Cache % address #js {:ignoreVary true}))))

(defn- open-page
  "The network comes first: it has the newest version, and the login when it is
   needed."
  [request]
  (.catch (js/fetch request)
          (fn [failure]
            (.then (kept page)
                   #(or % (throw failure))))))

(defn- open-file
  "The name of a file changes with what it has, or the version of the site
   does."
  [request address]
  (.then (kept address)
         #(or % (js/fetch request))))

(defn- on-fetch
  [^js/FetchEvent event]
  (let [request (.-request event)
        address (js/URL. (.-url request))
        path    (.-pathname address)]
    (cond
      (or (not (identical? (.-origin address) (.-origin js/location)))
          (.test elsewhere path))
      nil

      (identical? "navigate" (.-mode request))
      (.respondWith event (open-page request))

      (.includes (.-files ^js (site)) path)
      (.respondWith event (open-file request path)))))

(defn start!
  "Listens to the browser. A new version waits for the pages of the old one to
   close: they still need its files."
  []
  (js/self.addEventListener "install"
                            #(.waitUntil ^js/ExtendableEvent % (keep-site)))
  (js/self.addEventListener "activate"
                            #(.waitUntil ^js/ExtendableEvent %
                                         (forget-old-sites)))
  (js/self.addEventListener "fetch" on-fetch))
