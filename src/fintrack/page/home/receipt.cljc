(ns fintrack.page.home.receipt
  "Attaches the file that proves an entry. Its window has the `:entry`."
  (:require
   [fintrack.server.attachments :as attachments]
   [fintrack.state.window :as window]
   [fintrack.ui.button :as button]
   [fintrack.ui.files :as files]
   [fintrack.ui.names :as names]
   [fintrack.ui.page :as page]
   [fintrack.ui.window :as form]))

(def title
  "How the screen calls a receipt."
  "Comprovante")

(defn link
  "Draws what shows the file in another tab.
   - entry: the entry"
  [entry]
  [:a
   {:href       (attachments/receipt-address (:id entry))
    :target     "_blank"
    :rel        "noreferrer"
    :aria-label (str "Ver comprovante de " (names/entry entry))}
   "Ver comprovante"])

(defn- removing
  [{:keys [id entry]}]
  {:kind    :question
   :title   title
   :text    "Remover o comprovante? Não dá para desfazer."
   :confirm "Remover"
   :request (attachments/removing-receipt (:id entry))
   :then    [:window/close id]})

(defn- body
  [state {:keys [id entry]
          :as   shown}]
  (page/joined
   [:p.upload-note
    (str "Uma foto ou um PDF de até 2 MB para “"
         (:description entry)
         "”. Fotos grandes são reduzidas.")]
   (when (:has-receipt entry)
     [:div.receipt
      (link entry)
      (button/quiet "Remover" nil [:window/open (removing shown)])
      [:p "Enviar outro troca o atual."]])
   (form/files-field state
                     shown
                     {:accept  files/receipt
                      :confirm "Enviar"
                      :action  [:receipt/save id]})))

(def window
  "The description of the window."
  {:title title
   :body  body})

(def handlers
  "What the window does for each action."
  {:receipt/save (fn [state id]
                   (let [{:keys [entry chosen]
                          :as   shown} (window/by-id state id)]
                     (window/submit state
                                    shown
                                    (attachments/saving-receipt
                                     (:id entry)
                                     (first chosen)))))})
