(ns fintrack.ui.movement
  "The fields of money that comes in or goes out, whenever it happens. The
   description of a new one suggests its category, until the person chooses it.

   What the person did with them is in the `:movement` of the window: the last
   `:described` text, the `:category`, the `:direction`, and the `:origin` of
   both, which is one of `origins`."
  (:require
   [clojure.string :as str]
   [fintrack.server.categories :as categories]
   [fintrack.server.entries :as entries]
   [fintrack.state.effect :as effect]
   [fintrack.state.query :as query]
   [fintrack.state.window :as window]
   [fintrack.ui.field :as field]
   [fintrack.ui.names :as names]
   [fintrack.ui.typed :as typed]))

(def origins
  "Where the category and the direction came from."
  #{:usual :suggested :chosen})

(def ^:private description-limit 200)

(def ^:private note-limit 1000)

(def readers
  "The reader of each field."
  {:description  typed/text
   :category     typed/text
   :direction    (typed/one-of entries/direction->code)
   :amount-cents typed/amount
   :note         typed/text
   :account      typed/optional-text})

(defn- following
  "What the fields follow in a window. The categories may arrive later, and then
   the first one is the usual one."
  [state {:keys [movement initial]}]
  (let [{:keys [category direction]} initial
        usual                        (:id (first (names/selectable
                                                  category
                                                  (query/loaded
                                                   state
                                                   [:categories]))))]
    (merge {:described ""
            :category  (or category usual)
            :direction (or direction :expense)
            :origin    (if initial :chosen :usual)}
           movement)))

(defn view
  "Draws the fields.
   - state: the state
   - window: the window, whose `:initial` is what the fields start with, or nil
     for something new
   - refused: the codes of the refused fields
   - options: the `:amount-label`, when it is not the usual one, and the fields
     that say when it happens, `:moment`"
  [state
   window
   refused
   options]
  (let [{:keys [id initial]}                window
        {:keys [amount-label moment]}       options
        known                               (query/loaded state [:categories])
        {:keys [category direction origin]} (following state window)
        named                               #(field/named % refused)]
    (list
     (field/input (named :description)
                  {:maxlength     (str description-limit)
                   :default-value (:description initial)
                   :on            {:change [:movement/describe
                                            id
                                            :event/value]}})
     (field/amount (cond-> (named :amount-cents)
                     amount-label (assoc :label amount-label))
                   (:amount-cents initial))
     (field/followed-choice (named :direction)
                            (entries/direction->code direction)
                            [:movement/choose-direction id]
                            (map (fn [option]
                                   {:value (entries/direction->code option)
                                    :label (names/direction->name option)})
                                 entries/directions))
     (field/followed-choice (cond-> (named :category)
                              (= :suggested origin)
                              (assoc :note "Sugerida pela descrição"))
                            category
                            [:movement/choose-category id]
                            (map (fn [option]
                                   {:value (:id option)
                                    :label (names/option
                                            option
                                            (names/category known
                                                            (:id option)))})
                                 (names/selectable (:category initial) known)))
     (field/account refused
                    (query/loaded state [:accounts])
                    (:account initial))
     moment
     (field/input (assoc (named :note) :required? false)
                  {:maxlength     (str note-limit)
                   :placeholder   "Escreva #viagem para criar uma etiqueta"
                   :default-value (:note initial)}))))

(defn- follow
  [state
   id
   how]
  (if-let [window (window/by-id state id)]
    (window/change state id assoc :movement (how (following state window)))
    state))

(defn- describe
  "Asks what an entry probably is. The last description wins."
  [state
   id
   written]
  (let [description (str/trim written)
        window      (window/by-id state id)
        now         (when window
                      (following state window))]
    (if (or (nil? now)
            (= :chosen (:origin now))
            (= description (:described now)))
      state
      (cond-> (follow state id #(assoc % :described description))
        (not= "" description)
        (effect/send-request (categories/suggesting description)
                             [:movement/suggested id description])))))

(defn- suggested
  "It only helps: a request that fails changes nothing. The person may have
   chosen while the services were thinking."
  [state
   id
   description
   {:keys [value]}]
  (let [{:keys [category direction]} value
        known                        (query/loaded state [:categories])]
    (follow state
            id
            (fn [{:keys [origin described]
                  :as   now}]
              (if (and category
                       direction
                       (not= :chosen origin)
                       (= description described)
                       (some #(= category (:id %))
                             (names/selectable nil known)))
                (assoc now
                       :origin :suggested
                       :category category
                       :direction direction)
                now)))))

(defn- choose-category
  "A salary comes in. Any other choice of the person stays as it is."
  [state
   id
   chosen]
  (let [known   (query/loaded state [:categories])
        income? #(names/only-income? known %)]
    (follow state
            id
            (fn [{:keys [category direction]
                  :as   now}]
              (assoc now
                     :origin :chosen
                     :category chosen
                     :direction (cond
                                  (= (income? chosen) (income? category))
                                  direction

                                  (income? chosen)
                                  :income

                                  :else
                                  :expense))))))

(defn- choose-direction
  "A suggestion would undo it, so there is none from then on."
  [state
   id
   code]
  (let [chosen ((:direction readers) code)]
    (follow state id #(assoc % :origin :chosen :direction chosen))))

(def handlers
  "What these fields do for each action."
  {:movement/describe         describe
   :movement/suggested        suggested
   :movement/choose-category  choose-category
   :movement/choose-direction choose-direction})
