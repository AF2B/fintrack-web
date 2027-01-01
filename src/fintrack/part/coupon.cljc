(ns fintrack.part.coupon
  "Fiscal coupons: reading one, recording it in an entry, and showing what was
   bought with an entry."
  (:require
   [clojure.string :as str]
   [fintrack.server.attachments :as attachments]
   [fintrack.server.categories :as categories]
   [fintrack.server.entries :as entries]
   [fintrack.state.effect :as effect]
   [fintrack.state.months :as months]
   [fintrack.state.query :as query]
   [fintrack.state.task :as task]
   [fintrack.state.window :as window]
   [fintrack.ui.button :as button]
   [fintrack.ui.field :as field]
   [fintrack.ui.files :as files]
   [fintrack.ui.movement :as movement]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.ui.typed :as typed]
   [fintrack.ui.window :as form]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]
   [fintrack.value.quantity :as quantity]))

(def title
  "How the screen calls a coupon."
  "Cupom fiscal")

(def ^:private remove-title "Remover cupom")

(def ^:private video-id "coupon-video")

(def ^:private link-limit 2000)

(def ^:private description-limit 200)

(def ^:private refused-by-office "tax_office_unavailable")

;; What was bought.

(defn- items-table
  "Two items can be equal: only the place tells them apart."
  [items]
  (table/stacked :place
                 [(table/words "Item" :description)
                  (table/number "Quantidade"
                                #(str (quantity/display (:quantity-e4 %))
                                      " "
                                      (:unit %)))
                  (table/number "Preço"
                                #(cents/display (:unit-price-cents %)))
                  (table/number "Total" #(cents/display (:total-cents %)))]
                 (map-indexed #(assoc %2 :place %1) items)))

(defn- summary
  [{:keys [date total-cents]}]
  (words/listed (calendar/display-day date) (cents/display total-cents)))

;; Reading one.

(defn- link-task
  [window]
  (conj (window/task-of window) :link))

(defn- camera
  [{:keys [id looking? camera-failed?]}]
  (cond
    camera-failed?
    [:p {:role "alert"}
     (str "A câmera não abriu. Permita o uso dela no navegador, ou cole o "
          "link.")]

    looking?
    [:figure.camera
     [:video
      {:id                   video-id
       :muted                true
       :playsinline          true
       :aria-label           "Imagem da câmera"
       :replicant/on-mount   [:coupon/look id]
       :replicant/on-unmount [:coupon/stop-looking]}]
     [:figcaption "Aponte para o QR code do cupom."]]))

(defn- link-form
  [state {:keys [id link]
          :as   window}]
  (let [task-id  (link-task window)
        running? (task/running? state task-id)
        cause    (task/failure state task-id)]
    [:form.coupon-link {:on {:submit [:coupon/read-link id]}}
     [:div.coupon-link-row
      (field/input (field/named :link #{})
                   {:type      "url"
                    :pattern   "https?://.*"
                    :maxlength (str link-limit)
                    :value     (or link "")
                    :on        {:input [:coupon/type-link id :event/value]}})
      (button/view {:kind      :secondary
                    :label     (if running? "Lendo…" "Ler link")
                    :disabled? running?})]
     (page/failure cause)
     ;; Only then the services know that the link is of a tax office.
     (when (= refused-by-office (:code cause))
       [:a {:href   link
            :target "_blank"
            :rel    "noreferrer"}
        "Abrir o link em outra aba"])]))

(defn- reading
  [state {:keys [id looking?]
          :as   window}]
  (page/joined
   [:p.upload-note
    (str "Leia o QR code do cupom para guardar cada item da compra e "
         "acompanhar os preços.")]
   [:div.coupon-ways
    (if (:camera? state)
      (button/secondary (if looking? "Fechar câmera" "Abrir câmera")
                        [:coupon/toggle-camera id])
      [:p.coupon-note
       (str "Este navegador não lê QR code. Use a câmera do celular, copie o "
            "link que ela mostra e cole aqui.")])
    (camera window)
    (link-form state window)
    [:p.coupon-note
     (str "Ou envie a página do cupom salva no computador (HTML), ou o XML da "
          "nota.")]]
   (form/files-field state
                     window
                     {:accept  files/coupon
                      :confirm "Enviar"
                      :action  [:coupon/read-file id]})))

(defn- read-with
  [state
   id
   task-id
   request]
  (task/run state
            task-id
            {:request request
             :done    [:coupon/found id task-id]}))

(defn- read-link
  [state id]
  (let [{:keys [link]
         :as   window} (window/by-id state id)]
    (read-with state
               id
               (link-task window)
               (attachments/reading-link (str/trim (or link ""))))))

(defn- see
  "The link stays there, to be opened when the tax office refuses it."
  [state
   id
   link]
  (if (window/by-id state id)
    (-> state
        (window/change id assoc :looking? false :link link)
        (read-link id))
    state))

(defn- found
  [state
   id
   task-id
   coupon]
  (task/run state
            task-id
            {:request (attachments/matching coupon)
             :done    [:coupon/matched id task-id coupon]}))

(defn- matched
  "The suggestion of a category only helps: it may fail."
  [state
   id
   task-id
   coupon
   matches]
  (task/run state
            task-id
            {:request (categories/suggesting (:store coupon))
             :done    [:coupon/reviewed id coupon matches]
             :failed  [:coupon/reviewed id coupon matches]}))

(defn- reviewed
  [state
   id
   coupon
   matches
   suggestion]
  (let [{:keys [category direction]} suggestion
        {:keys [recorded similar]}   matches]
    (-> state
        (window/close id)
        (window/open {:kind     :coupon-record
                      :coupon   coupon
                      :recorded recorded
                      :similar  similar
                      :chosen   (:id (first similar))
                      :category (when (= :expense direction)
                                  category)}))))

;; Recording it.

(defn- place-of
  "Returns the entry that receives the items, or nil for a new one. When only
   the items of a new one failed, it is the one that was created."
  [{:keys [created chosen similar]}]
  (or created
      (first (filter #(= chosen (:id %)) similar))))

(defn- new-entry
  "What the fields of a new entry start with."
  [state {:keys [coupon category]}]
  (let [{:keys [store total-cents]} coupon
        usual                       (first (names/selectable
                                            nil
                                            (query/loaded state
                                                          [:categories])))]
    {:description  (subs store 0 (min description-limit (count store)))
     :category     (or category (:id usual))
     :direction    :expense
     :amount-cents total-cents
     :note         ""}))

(defn- entry-label
  [accounts {:keys [description date account]}]
  (words/listed description
                (calendar/display-day date)
                (:name (first (filter #(= account (:id %)) accounts)))))

(defn- entry-choice
  [state {:keys [id similar chosen]}]
  (let [accounts (query/loaded state [:accounts])]
    (field/followed-choice
     (cond-> (field/named :transaction #{})
       chosen (assoc :note
                     (str "Achamos um gasto igual na planilha. Os itens vão "
                          "para ele, sem contar duas vezes.")))
     (or chosen "")
     [:coupon/choose-entry id]
     (conj (mapv (fn [entry]
                   {:value (:id entry)
                    :label (entry-label accounts entry)})
                 similar)
           {:value ""
            :label "Criar um novo"}))))

(defn- record-form
  [state {:keys [id similar created coupon invalid]
          :as   window}]
  (let [task-id  (window/task-of window)
        cause    (task/failure state task-id)
        running? (task/running? state task-id)
        refused  (into (set invalid) (:fields cause))]
    [:form.form {:on {:submit [:coupon/record id :event/form]}}
     [:div.form-fields
      (when created
        [:p
         (str "O gasto já está na planilha. Faltam só os itens: tente de "
              "novo.")])
      (when (and (nil? created) (seq similar))
        (entry-choice state window))
      (when-not (place-of window)
        (movement/view state
                       (assoc window :initial (new-entry state window))
                       refused
                       {:moment (field/day (field/named :date refused)
                                           (:date coupon))}))]
     (page/failure cause)
     [:div.buttons {:replicant/key :buttons}
      (button/secondary words/cancel [:window/close id])
      (button/submit (if running? words/saving "Guardar cupom") running?)]]))

(defn- recorded-already
  [{:keys [id recorded]}]
  (let [{:keys [description date]} recorded]
    (page/joined
     [:p (str "Este cupom já está em “"
              description
              "”, de "
              (calendar/display-day date)
              ".")]
     [:div.buttons {:replicant/key :buttons}
      (button/secondary words/close [:window/close id])])))

(defn- recording
  [state {:keys [coupon recorded]
          :as   window}]
  (let [{:keys [items]} coupon
        howmany         (count items)]
    (page/joined
     [:p.coupon-summary (summary coupon)]
     [:details.coupon-items
      [:summary (if (= 1 howmany)
                  "Ver o item"
                  (str "Ver os " howmany " itens"))]
      (items-table items)]
     (if recorded
       (recorded-already window)
       (record-form state window)))))

(defn- save-items
  [state
   id
   place
   failed]
  (let [{:keys [coupon]
         :as   window} (window/by-id state id)]
    (task/run state
              (window/task-of window)
              {:request  (attachments/saving-coupon (:id place) coupon)
               :changes? true
               :failed   failed
               :done     [:coupon/recorded id place]})))

(defn- create-entry
  [state
   id
   entry]
  (task/run state
            (window/task-of {:id id})
            {:request  (entries/creating id entry)
             :changes? true
             :done     [:coupon/entry-created id (:date entry)]}))

(defn- record
  [state
   id
   written]
  (let [window (window/by-id state id)]
    (if-let [place (place-of window)]
      (save-items state id place nil)
      (form/submit-checked state
                           window
                           (typed/values written
                                         (assoc movement/readers
                                                :date
                                                typed/day))
                           #(create-entry %1 id %2)))))

(defn- entry-created
  [state
   id
   date
   created]
  (let [place {:id   (:id created)
               :date date}]
    (save-items state id place [:coupon/items-failed id place])))

(defn- items-failed
  "Trying again goes to the entry that was created."
  [state
   id
   place
   cause]
  (-> state
      (window/change id assoc :created place)
      (task/fail (window/task-of {:id id}) cause)))

(defn- recorded
  "Shows where the coupon went."
  [state
   id
   place
   _]
  (-> state
      (months/choose (calendar/month-of (:date place)))
      (window/close id)))

;; Showing it.

(defn- removing
  [{:keys [id entry]}]
  {:kind    :question
   :title   remove-title
   :text    (str "Remover os itens deste lançamento? O valor continua na "
                 "planilha. Não dá para desfazer.")
   :confirm remove-title
   :request (attachments/removing-coupon entry)
   :then    [:window/close id]})

(defn- showing
  [state {:keys [id entry closed?]
          :as   window}]
  (page/joined
   (page/loaded (query/remote state [:coupon entry])
                (fn [{:keys [store items]
                      :as   coupon}]
                  (list
                   [:p.coupon-summary store [:span (summary coupon)]]
                   (items-table items))))
   [:div.buttons {:replicant/key :buttons}
    ;; What is in a closed month cannot be removed.
    (when-not closed?
      (button/quiet remove-title nil [:window/open (removing window)]))
    (button/secondary words/close [:window/close id])]))

(def windows
  "The windows of this part:

   - `:coupon-read` reads a coupon, and records nothing yet;
   - `:coupon-record` records the one that was read;
   - `:coupon-view` shows the one of an `:entry`, which cannot be removed from a
     month that is `:closed?`."
  {:coupon-read   {:title title
                   :body  reading}
   :coupon-record {:title (fn [_ {:keys [coupon]}]
                            (str "Cupom de " (:store coupon)))
                   :wide? true
                   :needs (constantly [[:categories] [:accounts]])
                   :body  recording}
   :coupon-view   {:title title
                   :wide? true
                   :needs (fn [_ {:keys [entry]}]
                            [[:coupon entry]])
                   :body  showing}})

(def handlers
  "What this part does for each action."
  {:coupon/type-link     (fn [state id written]
                           (-> state
                               (task/clear (link-task {:id id}))
                               (window/change id assoc :link written)))
   :coupon/read-link     read-link
   :coupon/read-file     (fn [state id]
                           (let [{:keys [chosen]
                                  :as   window} (window/by-id state id)]
                             (read-with state
                                        id
                                        (window/task-of window)
                                        (attachments/reading-file
                                         (first chosen)))))
   :coupon/toggle-camera (fn [state id]
                           (window/change state
                                          id
                                          #(-> %
                                               (dissoc :camera-failed?)
                                               (update :looking? not))))
   :coupon/look          (fn [state id]
                           (effect/add state
                                       [:camera/start
                                        {:id     video-id
                                         :seen   [:coupon/see id]
                                         :failed [:coupon/camera-failed id]}]))
   :coupon/stop-looking  (fn [state]
                           (effect/add state [:camera/stop video-id]))
   :coupon/camera-failed (fn [state id]
                           (window/change state
                                          id
                                          assoc
                                          :looking? true
                                          :camera-failed? true))
   :coupon/see           see
   :coupon/found         found
   :coupon/matched       matched
   :coupon/reviewed      reviewed
   :coupon/choose-entry  (fn [state id chosen]
                           (window/change state
                                          id
                                          assoc
                                          :chosen
                                          (typed/optional-text chosen)))
   :coupon/record        record
   :coupon/entry-created entry-created
   :coupon/items-failed  items-failed
   :coupon/recorded      recorded})
