(ns fintrack.tooling.site
  "Puts the site together: the compiled program, the sheets, the fonts of the
   design system and the service worker."
  (:require
   [babashka.fs :as fs]
   [babashka.process :as process]
   [clojure.string :as str]
   [fintrack.tooling.bundle :as bundle]
   [fintrack.tooling.server :as server]))

(def ^:private design-system
  "The design system is private: whoever has no access to it runs the tests, but
   does not build the site."
  {:url    "https://github.com/AF2B/borba-design-system.git"
   :tag    "v1.0.2"
   :commit "ba1d89ac61c7e0c80171b8de6214df9f63d05a19"
   :folder "target/design-system"})

(def ^:private built "dist")

(def ^:private developed "target/dev")

(def ^:private template "index.html")

(def ^:private preview-port 4173)

(def ^:private development-port 5173)

(def ^:private usual-gateway "http://127.0.0.1:8080")

(defn- run!!
  "Runs a command, and stops everything when it fails."
  [& command]
  (apply process/shell command))

(defn- head-of
  [folder]
  (when (fs/exists? (fs/path folder ".git"))
    (str/trim (:out (process/shell {:out :string}
                                   "git" "-C" folder "rev-parse" "HEAD")))))

(defn- design-file
  [& parts]
  (str (apply fs/path (:folder design-system) parts)))

(defn- fetch-design-system!
  "Brings the design system once for each version, and refuses a tag that is not
   the known one anymore."
  []
  (let [{:keys [url tag commit folder]} design-system]
    (when (not= commit (head-of folder))
      (fs/delete-tree folder)
      (fs/create-dirs (fs/parent folder))
      (run!! "git" "-c" "advice.detachedHead=false" "clone" "--quiet"
             "--depth" "1" "--branch" tag url folder))
    (when (not= commit (head-of folder))
      (throw (ex-info "The tag of the design system moved" design-system)))))

(defn- style
  []
  (let [sheets (concat [(slurp (design-file "tokens.css"))
                        (bundle/with-fonts-of-site
                          (slurp (design-file "fonts.css")))]
                       (map #(slurp (str "src/styles/" %))
                            (bundle/imported (slurp "src/styles/site.css"))))]
    (str (str/join "\n" (map bundle/smaller sheets)) "\n")))

(defn- files-under
  "Returns the bytes of every file of a folder, by its address."
  [folder prefix]
  (into {}
        (comp (filter fs/regular-file?)
              (map (fn [file]
                     [(str prefix (fs/unixify (fs/relativize folder file)))
                      (fs/read-all-bytes file)])))
        (fs/glob folder "**")))

(defn- write!
  [path content]
  (let [file (fs/path built (subs path 1))]
    (fs/create-dirs (fs/parent file))
    (fs/write-bytes file content)))

(defn- write-site!
  []
  (let [program (fs/read-all-bytes "target/release/js/main.js")
        sheet   (bundle/utf-8 (style))
        script  (bundle/hashed-path "main" "js" program)
        styles  (bundle/hashed-path "site" "css" sheet)
        page    (bundle/page (slurp template) [styles] script)
        files   (merge (files-under "public" "/")
                       (files-under (design-file "fonts") "/fonts/")
                       {script           program
                        styles           sheet
                        bundle/page-path (bundle/utf-8 page)})
        worker  (bundle/worker (slurp "target/release/worker/worker.js")
                               files)]
    (fs/delete-tree built)
    (run! (fn [[path content]]
            (write! path content))
          (assoc files bundle/worker-path (bundle/utf-8 worker)))))

(defn build
  "Builds the site into `dist/`."
  [_]
  (fetch-design-system!)
  (run!! "clojure" "-M:cljs" "release" "app" "worker")
  (write-site!))

(defn preview
  "Serves the site that was built.
   - options: a map of the address of the `:gateway`"
  [options]
  (server/start! [built] preview-port (:gateway options usual-gateway))
  @(promise))

(defn develop
  "Compiles the program after each change, and serves it with the sheets as they
   are in the sources.
   - options: a map of the address of the `:gateway`"
  [options]
  (fetch-design-system!)
  (fs/create-dirs developed)
  (spit (str (fs/path developed "index.html"))
        (bundle/page (slurp template)
                     ["/design-system/tokens.css"
                      "/design-system/fonts.css"
                      "/styles/site.css"]
                     "/js/main.js"))
  (server/start! [developed "public" "src" "target"]
                 development-port
                 (:gateway options usual-gateway))
  (run!! "clojure" "-M:cljs" "watch" "app"))
