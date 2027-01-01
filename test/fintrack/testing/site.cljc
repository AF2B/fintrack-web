(ns fintrack.testing.site
  "Uses the whole site as a person does, without a browser. The services are
   replaced by the answers that each test chooses, and everything that the site
   asks for happens at once, in the order of a browser: what it does by itself
   first, and what comes from the network later.

   An answer is a map of its `:status` and of its `:body`. The answers of a
   test are a map of the request, such as `GET /months`, to one answer for each
   time that it is made: the last one stays."
  (:require
   [clojure.set :as set]
   [clojure.string :as str]
   [clojure.test :refer [is]]
   [clojure.walk :as walk]
   [fintrack.failure :as failure]
   [fintrack.frame :as frame]
   [fintrack.http :as http]
   [fintrack.program :as program]
   [fintrack.testing.page :as page]
   [fintrack.testing.style :as style]))

(def request-id
  "The number of every answer."
  "01a2a7c3-347e-7a42-9fc8-8a14e124e088")

(def today
  "The day of every test. It is after the months of the sample."
  "2026-06-10")

(def ^:private first-moment-ms 1781100000000)

(def ^:private minute-ms 60000)

(def ^:private soon-ms
  "What the site does after a longer time does not happen in a test."
  10000)

(def ^:private most-steps
  "A site that never stops is a defect."
  5000)

;; Answers.

(defn json
  "Returns a value as the services write it.
   - value: the value, whose maps have keywords as keys"
  [value]
  (walk/stringify-keys value))

(defn gives
  "Answers a request with a value.
   - request: the request
   - body: the JSON"
  [request body]
  {request [{:status 200
             :body   body}]})

(defn accepts
  "Does what was asked, with nothing to say.
   - request: the request"
  [request]
  {request [{:status 204
             :body   nil}]})

(defn refuses
  "Refuses a request.
   - request: the request
   - status: the status
   - code: the code of the problem
   - others: what else the problem has, such as its `:fields`"
  [request
   status
   code
   &
   {:as others}]
  {request [{:status status
             :body   (json (assoc others :code code))}]})

(defn in-turn
  "Answers the same request in another way each time.
   - request: the request
   - steps: the answers, as the other functions give them"
  [request & steps]
  {request (into [] (mapcat (comp first vals)) steps)})

(defn answer!
  "Changes what the services say from now on.
   - site: the site
   - answers: the answers"
  [site answers]
  (swap! site update :answers merge answers))

;; The browser.

(defn- drawn
  [site]
  (page/element [] [] (frame/view (:state @site))))

(defn- refuse-repeated-ids
  [nodes]
  (let [ids (keep #(get-in % [:attributes :id]) nodes)]
    (when (and (seq ids) (not (apply distinct? ids)))
      (throw (ex-info "Two elements with the same id"
                      {:ids (filter #(< 1 (val %)) (frequencies ids))})))))

(defn- refuse-unknown-actions
  [nodes]
  (let [asked   (into #{}
                      (comp (mapcat #(vals (get-in % [:attributes :on])))
                            (map first))
                      nodes)
        unknown (set/difference asked (set (keys program/handlers)))]
    (when (seq unknown)
      (throw (ex-info "Actions that nobody handles" {:kinds unknown})))))

(def ^:private styled-classes
  (style/read-classes))

(defn- refuse-unknown-classes
  [nodes]
  (let [unknown (set/difference (into #{} (mapcat page/classes) nodes)
                                styled-classes)]
    (when (seq unknown)
      (throw (ex-info "Classes without a style" {:classes unknown})))))

(defn- refuse-buttons-without-key
  "What is above the buttons may arrive later. Without a key, the browser would
   draw them again, and a person would lose the focus."
  [nodes]
  (let [unkeyed? (fn [{:keys [attributes]
                       :as   node}]
                   (and (contains? (set (page/classes node)) "buttons")
                        (not (:replicant/key attributes))))]
    (when-let [node (first (filter unkeyed? nodes))]
      (throw (ex-info "Buttons without a key" {:node node})))))

(defn- identity-of
  "What tells a control from another one while the page is drawn again."
  [{:keys [scope attributes]}]
  [scope ((some-fn :id :name :aria-label) attributes)])

(defn- hook
  "What the site does when an element arrives or leaves. The windows are left
   out: the browser opens them."
  [node moment]
  (let [[kind :as action] (get-in node [:attributes moment])]
    (when (and action (not= "dialog" (namespace kind)))
      action)))

(defn- tell-hooks!
  [site nodes]
  (let [hooked  (filter #(hook % :replicant/on-mount) nodes)
        present (into {} (map (juxt identity-of identity)) hooked)
        before  (:hooked @site)
        gone    (vals (apply dissoc before (keys present)))
        arrived (vals (apply dissoc present (keys before)))]
    (swap! site assoc :hooked present)
    (swap! site update :at-once into
           (concat (keep #(hook % :replicant/on-unmount) gone)
                   (keep #(hook % :replicant/on-mount) arrived)))))

(defn- draw!
  "A control that left the page forgets what was typed in it."
  [site]
  (let [shown (drawn site)
        nodes (page/elements shown)]
    (refuse-repeated-ids nodes)
    (refuse-unknown-actions nodes)
    (refuse-unknown-classes nodes)
    (refuse-buttons-without-key nodes)
    (swap! site assoc :page shown)
    (swap! site update :typed select-keys (map identity-of nodes))
    (tell-hooks! site nodes)))

(defn- world
  [site]
  (let [{:keys [now ids storage]} (swap! site update :ids inc)]
    {:now      now
     :today    today
     :fresh-id (str "id-" ids)
     :kept     storage}))

(defn- described-body
  [{:keys [body file files]}]
  (or body file files))

(defn- changed?
  [file]
  (and (map? file) (:changed? file)))

(defn- next-answer!
  [site request]
  (let [known (get-in @site [:answers request])]
    (when (next known)
      (swap! site update-in [:answers request] (comp vec rest)))
    (or (first known)
        {:status 404
         :body   nil})))

(defn- outcome!
  [site request]
  (let [{:keys [method path file save-as]} request
        named                              (str (http/method->name method)
                                                " "
                                                path)]
    (cond
      (changed? file)
      {:failure failure/changed-file}

      (not (:reachable? @site))
      {:failure failure/unreachable}

      :else
      (let [{:keys [status body]} (next-answer! site named)
            outcome               (http/outcome request
                                                {:status     status
                                                 :request-id request-id
                                                 :json       body})]
        (swap! site update :sent conj {:request named
                                       :method  method
                                       :body    (described-body request)
                                       :key     (:key request)})
        (if (and save-as (not (:failure outcome)))
          (do
            (swap! site update :saved conj save-as)
            {:value nil})
          outcome)))))

(defn- save!
  [site {:keys [place done]
         :as   kept}]
  (let [accepted? (not (:full? @site))]
    (when accepted?
      (swap! site assoc-in [:storage place] (:json kept)))
    (when done
      (swap! site update :at-once conj (conj done accepted?)))))

(defn- look!
  "A camera sees each code in its turn. Only a link matters."
  [site {:keys [id seen failed]}]
  (let [{:keys [camera]} @site
        link             (first (filter #(str/starts-with? % "http") camera))]
    (if camera
      (swap! site update :looking conj id)
      (swap! site update :later conj {:action failed}))
    (when link
      (swap! site update :later conj {:action (conj seen link)}))))

(defn- perform!
  [site [kind argument]]
  (case kind
    :http/send      (let [{:keys [token request done]} argument
                          outcome (assoc (outcome! site request) :token token)]
                      (swap! site update :later conj {:token  token
                                                      :action (conj done
                                                                    outcome)}))
    :http/cancel    (swap! site
                           update
                           :later
                           (partial filterv #(not= argument (:token %))))
    :timer/start    (when (< (:after-ms argument) soon-ms)
                      (swap! site update :later conj argument))
    :storage/save   (save! site argument)
    :storage/remove (swap! site update :storage dissoc argument)
    :route/go       (swap! site update :at-once conj [:route/show argument])
    :focus/on       (swap! site assoc :focused argument)
    :camera/start   (look! site argument)
    :camera/stop    (swap! site update :looking disj argument)))

(defn- take-action!
  "What the site does by itself comes before what the network brings."
  [site]
  (let [{:keys [at-once later]} @site]
    (if-let [action (first at-once)]
      (do
        (swap! site update :at-once (comp vec rest))
        action)
      (when-let [{:keys [action]} (first later)]
        (swap! site update :later (comp vec rest))
        action))))

(defn- run-all!
  [site]
  (loop [steps 0]
    (when (< most-steps steps)
      (throw (ex-info "The site never stops" {:later (:later @site)})))
    (when-let [action (take-action! site)]
      (let [state (program/step (:state @site) (world site) action)]
        (swap! site assoc :state state)
        (draw! site)
        (run! #(perform! site %) (:effects state))
        (recur (inc steps))))))

(defn act!
  "Runs an action and everything that comes of it.
   - site: the site
   - action: the action"
  [site action]
  (swap! site update :at-once conj action)
  (run-all! site))

(defn- start-at!
  [site path]
  (swap! site
         merge
         {:state   (assoc program/start :camera? (some? (:camera @site)))
          :at-once []
          :later   []
          :looking #{}
          :typed   {}
          :hooked  {}
          :focused nil})
  (act! site [:site/open path])
  site)

(defn open
  "Opens the site. Returns it.
   - path: the address
   - answers: what the services say
   - settings: the codes that a `:camera` sees, when the computer has one"
  [path
   answers
   &
   {:keys [camera]}]
  (start-at! (atom {:answers    answers
                    :camera     camera
                    :ids        0
                    :now        first-moment-ms
                    :reachable? true
                    :saved      []
                    :sent       []
                    :storage    {}})
             path))

(defn open-again!
  "Closes the site and opens it in the same browser.
   - site: the site
   - path: the address"
  [site path]
  (start-at! site path))

(defn cut-network!
  "From now on no request arrives.
   - site: the site"
  [site]
  (swap! site assoc :reachable? false))

(defn come-back!
  "The person comes back to the site.
   - site: the site"
  [site]
  (act! site [:site/return]))

(defn come-back-later!
  "The person comes back to the site a minute later.
   - site: the site"
  [site]
  (swap! site update :now + minute-ms)
  (come-back! site))

(defn restore-network!
  "The requests arrive again, and the person comes back.
   - site: the site"
  [site]
  (swap! site assoc :reachable? true)
  (come-back! site))

(defn fill-storage!
  "The browser has no room for anything else.
   - site: the site"
  [site]
  (swap! site assoc :full? true))

(defn looking?
  "Whether the camera is open.
   - site: the site"
  [site]
  (boolean (seq (:looking @site))))

;; Places.

(defn- of-role
  [role]
  (fn
    ([] [[role ""]])
    ([called] [[role called]])))

(def alert "A problem on the page." (of-role :alert))
(def article "A part that stands by itself." (of-role :article))
(def button "A button." (of-role :button))
(def checkbox "Something to mark." (of-role :checkbox))
(def dialog "A window." (of-role :dialog))
(def field "A control of a form, by its label." (of-role :field))
(def heading "A title." (of-role :heading))
(def link "A link." (of-role :link))
(def navigation "A menu." (of-role :navigation))
(def option "An option of a list." (of-role :option))
(def region "A part of a page, by its title." (of-role :region))
(def row "A line of a table." (of-role :row))
(def text "Anything that is written." (of-role :text))

(defn in
  "Returns a place inside others.
   - places: the places, from the outside"
  [& places]
  (into [] cat places))

(defn- described
  [place]
  (str/join " in it, "
            (map (fn [[role called]]
                   (str (name role) " “" called "”"))
                 place)))

(defn- found
  [site place]
  (page/matching (:page @site) place))

(defn- only
  [site place]
  (let [all (found site place)]
    (if (= 1 (count all))
      (first all)
      (throw (ex-info (str (described place) ": found " (count all) ", not 1")
                      {:page (page/contents (:page @site))})))))

;; What a person does.

(defn- current-value
  "What was typed stays until the site gives the control another value."
  [site node]
  (let [given                 (page/drawn-value node)
        {:keys [value instead-of]
         :as   typed}         (get-in @site [:typed (identity-of node)])
        {:keys [attributes]}  node
        controlled?           (or (contains? attributes :value)
                                  (contains? attributes :checked)
                                  (some #(get-in % [:attributes :selected])
                                        (page/elements node)))]
    (if (and typed (or (not controlled?) (= given instead-of)))
      value
      given)))

(defn- keep-typed!
  [site
   node
   value]
  (swap! site assoc-in [:typed (identity-of node)]
         {:value      value
          :instead-of (page/drawn-value node)}))

(defn- disabled?
  [node]
  (boolean (get-in node [:attributes :disabled])))

(defn- typed-in
  [site form]
  (into {}
        (keep (fn [{:keys [attributes]
                    :as   node}]
                (let [named (:name attributes)
                      value (current-value site node)]
                  (when (and named (not (disabled? node)) (not (false? value)))
                    [named (if (true? value) "on" value)]))))
        (filter #(#{"input" "select" "textarea"} (:tag %))
                (page/elements form))))

(defn- refused-by-browser?
  [site {:keys [attributes]
         :as   node}]
  (let [{:keys [required]} attributes
        value              (current-value site node)
        number             (when (= "number" (:type attributes))
                             (parse-long (str value)))]
    (boolean (or (and required (contains? #{"" false} value))
                 (and number
                      (or (< number (parse-long (:min attributes)))
                          (< (parse-long (:max attributes)) number)))))))

(defn- fire!
  "The element tells what happened to it, when somebody listens."
  [site
   node
   happened
   facts]
  (when-let [action (get-in node [:attributes :on happened])]
    (let [form   #(typed-in site (page/closest (:page @site) node "form"))
          filled (mapv #(if (= :event/form %) (form) (get facts % %)) action)]
      (act! site filled))))

(defn- submit!
  [site node]
  (let [form (page/closest (:page @site) node "form")]
    (when-not (some #(refused-by-browser? site %) (page/elements form))
      (fire! site form :submit {}))))

(defn click!
  "Clicks on something.
   - site: the site
   - place: where it is"
  [site place]
  (let [node (only site place)]
    (when (disabled? node)
      (throw (ex-info (str (described place) " is disabled") {})))
    (cond
      (page/checkbox? node)
      (let [checked? (not (current-value site node))]
        (keep-typed! site node checked?)
        (fire! site node :change {:event/checked checked?}))

      (= "submit" (get-in node [:attributes :type]))
      (submit! site node)

      :else
      (fire! site node :click {}))))

(defn- change!
  [site
   place
   value]
  (let [node (only site place)]
    (keep-typed! site node value)
    (fire! site node :input {:event/value value})
    (fire! site node :change {:event/value value})))

(defn write!
  "Types a text in the place of what was there.
   - site: the site
   - place: the field
   - written: the text"
  [site
   place
   written]
  (change! site place written))

(defn choose!
  "Chooses an option by what it says.
   - site: the site
   - place: the field
   - label: a part of the option"
  [site
   place
   label]
  (let [picked (->> (page/elements (only site place))
                    (filter #(= "option" (:tag %)))
                    (filter #(str/includes? (page/contents %) label))
                    first)]
    (if picked
      (change! site place (page/option-value picked))
      (throw (ex-info (str (described place) " has no option " label) {})))))

(defn attach!
  "Chooses files of the computer.
   - site: the site
   - place: the field
   - files: their names"
  [site
   place
   files]
  (fire! site (only site place) :click {})
  (fire! site (only site place) :change {:event/files (vec files)}))

;; What a person sees.

(defn sees
  "Something is on the page, only once.
   - site: the site
   - place: where it is"
  [site place]
  (is (= 1 (count (found site place)))
      (str (described place) "\n" (page/contents (:page @site)))))

(defn gone
  "Nothing is in a place.
   - site: the site
   - place: the place"
  [site place]
  (is (empty? (found site place)) (str (described place) " is still there")))

(defn- about
  [site
   place
   holds?]
  (let [all (found site place)]
    (if (= 1 (count all))
      (holds? (first all))
      (sees site place))))

(defn has
  "Something has texts inside it.
   - site: the site
   - place: where it is
   - written: the texts"
  [site
   place
   &
   written]
  (about site place
         (fn [node]
           (doseq [expected written]
             (is (str/includes? (page/contents node) (page/normalized expected))
                 (str (described place) " has " expected))))))

(defn has-not
  "Something has not a text inside it.
   - site: the site
   - place: where it is
   - written: the text"
  [site
   place
   written]
  (about site place
         #(is (not (str/includes? (page/contents %) (page/normalized written)))
              (str (described place) " has not " written))))

(defn value
  "A control has a value.
   - site: the site
   - place: the control
   - expected: the value"
  [site
   place
   expected]
  (about site place
         #(is (= expected (current-value site %)) (described place))))

(defn chosen
  "A list has a choice, by what it says.
   - site: the site
   - place: the list
   - expected: what the option says"
  [site
   place
   expected]
  (about site place
         (fn [node]
           (let [current (current-value site node)
                 picked  (first (filter #(and (= "option" (:tag %))
                                              (= current (page/option-value %)))
                                        (page/elements node)))]
             (is (= expected (page/contents picked)) (described place))))))

(defn attribute
  "An element has an attribute, or has not when the value is nil.
   - site: the site
   - place: the element
   - named: the attribute
   - expected: its value"
  [site
   place
   named
   expected]
  (about site place
         #(is (= expected (get-in % [:attributes named])) (described place))))

(defn disabled
  "Something takes no clicks.
   - site: the site
   - place: where it is"
  [site place]
  (about site place #(is (disabled? %) (described place))))

(defn enabled
  "Something takes clicks.
   - site: the site
   - place: where it is"
  [site place]
  (about site place #(is (not (disabled? %)) (described place))))

(defn- invalid?
  [site node]
  (or (= "true" (get-in node [:attributes :aria-invalid]))
      (refused-by-browser? site node)))

(defn invalid
  "A field is marked as wrong.
   - site: the site
   - place: the field"
  [site place]
  (about site place #(is (invalid? site %) (described place))))

(defn valid
  "A field is not marked as wrong.
   - site: the site
   - place: the field"
  [site place]
  (about site place #(is (not (invalid? site %)) (described place))))

(defn focused
  "The site moved the focus to something.
   - site: the site
   - place: where it is"
  [site place]
  (about site place
         #(is (= (:focused @site) (get-in % [:attributes :id]))
              (described place))))

(defn names
  "Returns what everything in a place is called, in the order of the page.
   - site: the site
   - place: the place"
  [site place]
  (page/names (:page @site) place))

(defn title
  "Returns what the tab of the browser is called.
   - site: the site"
  [site]
  (frame/title (:state @site)))

;; What the services received.

(defn- includes?
  "Whether a JSON has everything that another one has, and maybe more."
  [expected actual]
  (cond
    (map? expected)
    (and (map? actual)
         (every? (fn [[named wanted]]
                   (and (contains? actual named)
                        (includes? wanted (actual named))))
                 expected))

    (sequential? expected)
    (and (sequential? actual)
         (= (count expected) (count actual))
         (every? true? (map includes? expected actual)))

    :else
    (= expected actual)))

(defn bodies
  "Returns the body of each time that a request was made.
   - site: the site
   - request: the request"
  [site request]
  (into [] (comp (filter #(= request (:request %))) (map :body)) (:sent @site)))

(defn request-keys
  "Returns the key of each time that a request was made.
   - site: the site
   - request: the request"
  [site request]
  (into [] (comp (filter #(= request (:request %))) (map :key)) (:sent @site)))

(defn received
  "The services received a request whose body has some values.
   - site: the site
   - request: the request
   - expected: the values"
  [site
   request
   expected]
  (is (some #(includes? (json expected) %) (bodies site request))
      (str request " with " expected "\n" (bodies site request))))

(defn received-only
  "The services received a request with these bodies, and with no others.
   - site: the site
   - request: the request
   - expected: the bodies, in order"
  [site
   request
   &
   expected]
  (is (= (mapv json expected) (bodies site request)) request))

(defn untouched
  "Nothing was changed yet: the site only read.
   - site: the site"
  [site]
  (is (every? #(= :get (:method %)) (:sent @site))))

(defn saved-files
  "Returns the files that were saved in the computer.
   - site: the site"
  [site]
  (:saved @site))
