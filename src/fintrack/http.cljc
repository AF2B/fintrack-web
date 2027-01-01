(ns fintrack.http
  "Requests to the gateway, as data. A request is a map of `:method`, `:path`
   and, when there is something to read, the `:codec` of the answer. It may
   carry a `:body`, which is JSON, one `:file` or some `:files`, and a `:key`,
   which makes the services record once what arrives twice."
  (:require
   [clojure.string :as str]
   [fintrack.codec :as codec]
   [fintrack.failure :as failure])
  #?(:clj (:import
           (java.net URLEncoder)
           (java.nio.charset StandardCharsets))))

#?(:clj (set! *warn-on-reflection* true))

(def base-path
  "Where the gateway is, for the browser."
  "/api")

(def patience-ms
  "How long a request may take when a person waits for it without a network. A
   phone with a weak signal says that it has one, and waits for minutes."
  10000)

(def method->name
  "How each method is written."
  {:get    "GET"
   :post   "POST"
   :put    "PUT"
   :delete "DELETE"})

(def ^:private first-success 200)

(def ^:private last-success 299)

(def ^:private status->proxy-code
  "The proxies in front of the gateway refuse requests too, without a code."
  {401 "unauthenticated"
   413 "too_large"
   502 "service_unavailable"
   504 "service_unavailable"})

(defn address-of
  "Returns the address of a resource for the browser, such as a picture.
   - path: the path of the resource"
  [path]
  (str base-path path))

(defn- encoded
  [text]
  #?(:clj  (URLEncoder/encode (str text) StandardCharsets/UTF_8)
     :cljs (str/replace (js/encodeURIComponent text) "%20" "+")))

(defn with-query
  "Adds what is being looked for to a path. A nil or empty value is left out.
   - path: the path
   - pairs: each name and its value, in order"
  [path pairs]
  (let [asked (remove (fn [[_ value]]
                        (contains? #{"" nil} value))
                      pairs)]
    (str path
         (when (seq asked)
           "?")
         (str/join "&"
                   (map (fn [[title value]]
                          (str title "=" (encoded value)))
                        asked)))))

(defn reading
  "Describes the request that reads a resource.
   - path: the path of the resource
   - codec: the description of the answer"
  [path codec]
  {:method :get
   :path   path
   :codec  codec})

(defn sending
  "Describes the request that changes something and has no answer.
   - method: the method
   - path: the path of the resource"
  [method path]
  {:method method
   :path   path})

(defn with-body
  "Adds a value to a request.
   - request: the request
   - codec: the description of the value
   - value: the value"
  [request
   codec
   value]
  (assoc request :body (codec/encode codec value)))

(defn- refusal
  [{:keys [status request-id json]}]
  (let [problem (when (map? json) json)
        code    (if problem
                  (get problem "code")
                  (status->proxy-code status))]
    (cond-> {:kind   :refused
             :status status
             :fields (filterv string? (get problem "fields"))
             :lines  (mapv (fn [line]
                             {:source (or (get line "file")
                                          (get line "sheet")
                                          "")
                              :line   (get line "line" 0)
                              :column (get line "column" "")})
                           (filter map? (get problem "lines")))}
      (string? code) (assoc :code code)
      request-id     (assoc :request-id request-id))))

(defn outcome
  "Returns what an answer means: a map of `:value`, or of `:failure`.
   - request: the request
   - answer: a map of `:status`, `:request-id` and `:json`, which is nil when
     the answer has none"
  [request answer]
  (let [{:keys [codec]}       request
        {:keys [status json]} answer]
    (if (<= first-success status last-success)
      (let [value (when codec
                    (codec/decode codec json))]
        (if (codec/invalid? value)
          {:failure failure/unreadable}
          {:value value}))
      {:failure (refusal answer)})))
