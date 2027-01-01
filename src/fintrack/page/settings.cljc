(ns fintrack.page.settings
  "The categories of a person, and what can be done to all the data at once."
  (:require
   [fintrack.server.categories :as categories]
   [fintrack.server.entries :as entries]
   [fintrack.server.session :as session]
   [fintrack.state.query :as query]
   [fintrack.state.task :as task]
   [fintrack.state.window :as window]
   [fintrack.ui.button :as button]
   [fintrack.ui.download :as download]
   [fintrack.ui.field :as field]
   [fintrack.ui.files :as files]
   [fintrack.ui.page :as page]
   [fintrack.ui.table :as table]
   [fintrack.ui.typed :as typed]
   [fintrack.ui.window :as form]))

(def ^:private label-limit 40)

(def ^:private icon-limit 16)

(def ^:private add-title "Nova categoria")

(def ^:private restore-title "Restaurar backup")

(def ^:private restore-note
  (str "Troca TODOS os dados atuais pelos do arquivo: lançamentos, "
       "comprovantes, contas, histórico, metas e envelopes. O que o arquivo "
       "não tem é apagado. Não dá para desfazer. Aceita também os backups das "
       "versões antigas."))

(def ^:private clear-title "Limpar lançamentos")

;; The categories.

(defn- remove-button
  [{:keys [id label]}]
  (button/quiet "Remover"
                label
                [:window/open
                 {:kind    :question
                  :title   "Remover categoria"
                  :text    (str "Remover “"
                                label
                                "”? Os lançamentos antigos continuam com ela.")
                  :confirm "Remover"
                  :request (categories/removing id)}]))

(defn- category-table
  [known]
  (table/scrolling :id
                   [(table/text (field/label-of :label)
                                #(str (:icon %) " " (:label %)))
                    (table/muted "Origem"
                                 #(if (categories/custom? %)
                                    "Sua"
                                    "Do sistema"))
                    (table/actions #(when (categories/custom? %)
                                      (remove-button %)))]
                   (remove :removed known)))

(defn- categories-panel
  [state]
  (page/panel {:title   "Categorias"
               :actions [(button/secondary add-title
                                           [:window/open {:kind :category}])]}
              (page/loaded (query/remote state [:categories]) category-table)))

(def windows
  "The form of a category."
  {:category {:title  add-title
              :fields (fn [_ _ refused]
                        (list
                         (field/text (field/named :label refused)
                                     nil
                                     label-limit)
                         (field/input (assoc (field/named :icon refused)
                                             :required?
                                             false)
                                      {:maxlength   (str icon-limit)
                                       :placeholder "🏷️"})))
              :submit (fn [state shown written]
                        (form/submit-checked
                         state
                         shown
                         (typed/values written
                                       {:label typed/text
                                        :icon  typed/text})
                         #(window/submit %1
                                         shown
                                         (categories/creating %2))))}})

;; All the data.

(defn- line
  [note & controls]
  (into [:div.data-line [:p note]] controls))

(defn- restored-text
  [skipped]
  (if (zero? skipped)
    "Backup restaurado."
    (str "Backup restaurado. "
         skipped
         " rascunho(s) sem dados completos ficaram de fora.")))

(def ^:private restoring
  {:kind    :upload
   :title   restore-title
   :note    restore-note
   :accept  files/backup
   :confirm "Trocar tudo"
   :sending [:settings/restore]})

(def ^:private clearing
  {:kind    :question
   :title   clear-title
   :text    (str "Apagar todos os lançamentos dos meses abertos, parcelas "
                 "incluídas? Não dá para desfazer.")
   :confirm "Apagar tudo"
   :request entries/clearing})

(defn- danger
  [label shown]
  (button/view {:kind   :danger
                :label  label
                :action [:window/open shown]}))

(defn- data-panel
  [state]
  (page/panel
   {:title "Dados"}
   ;; It reaches everyone who shares the data.
   (when (:shared (query/loaded state [:session]))
     [:p
      (str "Esta é a conta da família. Apagar ou restaurar aqui muda os dados "
           "de todos.")])
   (line (str "Guarda em um arquivo tudo: lançamentos, comprovantes, contas, "
              "histórico, metas e envelopes.")
         (download/view state {:label "Fazer backup"
                               :path  session/backup-path
                               :name  "fintrack-backup.json"}))
   (line restore-note
         [:output (some-> (get-in state [:page :skipped]) restored-text)]
         (danger restore-title restoring))
   (line (str "Apaga os lançamentos dos meses abertos, parcelas incluídas. "
              "Meses fechados ficam.")
         (danger clear-title clearing))))

(defn- restore
  [state
   id
   [file]]
  (task/run state
            (window/task-of {:id id})
            {:request  (session/restoring file)
             :changes? true
             :done     [:settings/restored id]}))

(def page
  "The description of the page."
  {:needs (constantly [[:categories] [:session]])
   :view  #(list (page/heading "Ajustes")
                 (categories-panel %)
                 (data-panel %))})

(def handlers
  "What the page does for each action."
  {:settings/restore  restore
   :settings/restored (fn [state id {:keys [skipped-drafts]}]
                        (-> state
                            (window/close id)
                            (assoc-in [:page :skipped] skipped-drafts)))})
