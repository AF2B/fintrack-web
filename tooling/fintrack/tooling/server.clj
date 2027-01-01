(ns fintrack.tooling.server
  "Serves the site to who develops it, in the same way as the platform: the
   gateway is at `/api`, and any other address is a page of the site."
  (:require
   [babashka.fs :as fs]
   [babashka.http-client :as http]
   [clojure.string :as str]
   [org.httpkit.server :as server]))

(def ^:private gateway-prefix "/api")

(def ^:private of-the-connection
  "These headers are about one connection, and not about the request. The
   answer arrives here already without compression."
  #{"accept-encoding" "connection" "content-encoding" "content-length" "host"
    "transfer-encoding" "upgrade"})

(def ^:private extension->type
  {"css"  "text/css; charset=utf-8"
   "html" "text/html; charset=utf-8"
   "js"   "text/javascript; charset=utf-8"
   "json" "application/json"
   "map"  "application/json"
   "png"  "image/png"
   "svg"  "image/svg+xml"
   "ttf"  "font/ttf"})

(defn- file-in
  "An address never leaves the folder."
  [folder uri]
  (let [root (fs/normalize (fs/absolutize folder))
        file (fs/normalize (fs/path root (str/replace-first uri "/" "")))]
    (when (and (fs/starts-with? file root) (fs/regular-file? file))
      file)))

(defn- answer-file
  [file]
  {:status  200
   :headers {"Cache-Control" "no-cache"
             "Content-Type"  (get extension->type
                                  (fs/extension file)
                                  "application/octet-stream")}
   :body    (fs/file file)})

(defn- passed-on
  [headers]
  (into {}
        (remove #(of-the-connection (str/lower-case (name (key %)))))
        headers))

(defn- ask-gateway
  [gateway {:keys [uri query-string request-method headers body]}]
  (let [answer (http/request {:uri     (str gateway
                                            (subs uri (count gateway-prefix))
                                            (when query-string
                                              (str "?" query-string)))
                              :method  request-method
                              :headers (passed-on headers)
                              :body    body
                              :as      :stream
                              :throw   false})]
    {:status  (:status answer)
     :headers (passed-on (:headers answer))
     :body    (:body answer)}))

(defn- answer
  [folders gateway]
  (fn [{:keys [uri]
        :as   request}]
    (if (str/starts-with? uri (str gateway-prefix "/"))
      (try
        (ask-gateway gateway request)
        (catch java.io.IOException _
          {:status 502
           :body   "The gateway did not answer."}))
      (answer-file (some #(file-in % uri) folders)))))

(defn- with-page
  "An address without a file is a page of the site."
  [folders handler]
  (fn [{:keys [uri]
        :as   request}]
    (let [known? (or (str/starts-with? uri (str gateway-prefix "/"))
                     (some #(file-in % uri) folders))]
      (handler (if known?
                 request
                 (assoc request :uri "/index.html"))))))

(defn start!
  "Starts the server, only for this computer. Returns a function that stops it.
   - folders: where the files are, in the order of who wins
   - port: the port
   - gateway: the address of the gateway"
  [folders
   port
   gateway]
  (let [stop! (server/run-server (with-page folders (answer folders gateway))
                                 {:ip   "127.0.0.1"
                                  :port port})]
    (println (str "The site is at http://localhost:" port))
    stop!))
