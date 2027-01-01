(ns fintrack.browser.network
  "Sends the requests to the gateway, and saves the files that come back."
  (:require
   [fintrack.browser.picture :as picture]
   [fintrack.failure :as failure]
   [fintrack.http :as http]))

(def ^:private request-id-header "X-Request-ID")

(def ^:private request-key-header "Idempotency-Key")

(def ^:private files-field "files")

(defonce ^:private token->closing (atom {}))

(defn- readable
  "The browser refuses to read a file that changed after a person chose it, and
   the request would fail as if there were no network. Returns the promise of
   whether every file can be read."
  [files]
  (-> (js/Promise.all
       (into-array (map (fn [^js/File file]
                          (.arrayBuffer (.slice file 0 1)))
                        files)))
      (.then (constantly true) (constantly false))))

(defn- form-of
  [files]
  (let [form (js/FormData.)]
    (run! #(.append form files-field %) files)
    form))

(defn- content-of
  "Returns the promise of what the request carries."
  [{:keys [body file files shrink?]}]
  (js/Promise.resolve
   (cond
     body                 (js/JSON.stringify (clj->js body))
     (and file shrink?)   (picture/shrunk file)
     file                 file
     files                (form-of files)
     :else                js/undefined)))

(defn- headers-of
  [request]
  (cond-> {}
    (:body request) (assoc "Content-Type" "application/json")
    (:key request)  (assoc request-key-header (:key request))))

(defn- save-file!
  [blob file-name]
  (let [address (js/URL.createObjectURL blob)
        link    (js/document.createElement "a")]
    (set! (.-href link) address)
    (set! (.-download link) file-name)
    (.click link)
    (js/URL.revokeObjectURL address)))

(defn- parsed
  "An answer that is not a JSON, such as the page of a proxy, has nothing to
   read."
  [text]
  (try
    (js->clj (js/JSON.parse text))
    (catch :default _
      nil)))

(defn- outcome-of
  [{:keys [save-as]
    :as   request}
   ^js/Response response]
  (if (and save-as (.-ok response))
    (.then (.blob response)
           (fn [blob]
             (save-file! blob save-as)
             {:value nil}))
    (.then (.text response)
           (fn [text]
             (http/outcome request
                           {:status     (.-status response)
                            :request-id (.get (.-headers response)
                                              request-id-header)
                            :json       (parsed text)})))))

(defn- exchange
  [request signal]
  (-> (content-of request)
      (.then #(js/fetch (http/address-of (:path request))
                        #js {:method  (http/method->name (:method request))
                             :body    %
                             :headers (clj->js (headers-of request))
                             :signal  signal}))
      (.then #(outcome-of request %))))

(defn cancel!
  "Gives up on a request: nothing else is heard of it.
   - token: the request"
  [token]
  (when-let [^js/AbortController closing (@token->closing token)]
    (swap! token->closing dissoc token)
    (.abort closing)))

(defn- finish!
  [{:keys [token]}
   report!
   outcome]
  (when (contains? @token->closing token)
    (swap! token->closing dissoc token)
    (report! (assoc outcome :token token))))

(defn send!
  "Sends a request, unless one of its files changed.
   - order: a map of the `:request` and of its `:token`
   - report!: receives the outcome, which also has the token"
  [order report!]
  (let [{:keys [token request]}                order
        {:keys [file files patience-ms]} request
        closing                                (js/AbortController.)
        signal                                 (.-signal closing)]
    (swap! token->closing assoc token closing)
    (when patience-ms
      (js/setTimeout #(.abort closing) patience-ms))
    (-> (readable (cond-> (vec files)
                    file (conj file)))
        (.then #(if %
                  (exchange request signal)
                  {:failure failure/changed-file}))
        (.then #(finish! order report! %)
               #(finish! order report! {:failure failure/unreachable})))))
