(ns fintrack.ui.words
  "Texts that several parts of the screen use, and what a failure means to a
   person."
  (:require
   [clojure.string :as str]
   [fintrack.failure :as failure]))

(def save "Of the button that records a form." "Salvar")

(def saving "Of a form that is being recorded." "Salvando…")

(def cancel "Of the button that gives up." "Cancelar")

(def close "Of the button that leaves a window." "Fechar")

(def delete "Of the button that deletes." "Excluir")

(def edit "Of the button that changes." "Editar")

(def undo "Of the button that undoes." "Desfazer")

(def retry "Of the button that tries again." "Tentar de novo")

(def loading "Of a value on its way." "Carregando…")

(def actions "Title of the column with the buttons of a line." "Ações")

(def month "Title of a column with months." "Mês")

(def nothing "In the place of a value that does not exist." "—")

(def export-sheet "Of the button that saves a spreadsheet." "Exportar Excel")

(def import-sheet "Of the button that reads a spreadsheet." "Importar planilha")

(def report "Of the button that saves a report." "Relatório PDF")

(defn listed
  "Joins the parts that are there, with a dot between them.
   - parts: the texts, some of them empty or nil"
  [& parts]
  (str/join " · " (remove str/blank? parts)))

(def ^:private unknown-failure
  "Não foi possível falar com o servidor. Tente de novo.")

(def ^:private code->meaning
  {"unauthenticated"
   "Sua sessão terminou. Recarregue a página para entrar de novo."

   "cross_origin"
   "O pedido veio de outro site e foi recusado."

   "unknown_host"
   "Neste computador, abra o FinTrack por localhost."

   "not_found"
   "O item não existe mais. Recarregue a página."

   "invalid_request"
   "O pedido não foi entendido. Recarregue a página."

   "invalid_value"
   "Confira os campos marcados."

   "month_empty"
   "O mês não tem lançamentos."

   "month_closed"
   "O mês está fechado. Reabra o mês para mudar."

   "duplicate"
   "Já existe um item igual."

   "already_sent"
   (str "O envio anterior já tinha sido gravado, com outros dados. "
        "Feche e confira antes de enviar de novo.")

   "nothing_to_copy"
   "Nenhum mês anterior tem um limite que falte neste."

   "changed_since"
   (str "Uma ação mais nova mexeu nos mesmos lançamentos. "
        "Desfaça primeiro a mais nova.")

   "goal_changed"
   (str "O valor guardado mudou depois que você abriu a meta. "
        "Feche e abra de novo.")

   "plan_changed"
   (str "O parcelamento mudou depois que você abriu esta tela. "
        "Feche e confira.")

   "nothing_ahead"
   "Não há parcela futura neste parcelamento."

   "unreadable_backup"
   "O arquivo não é um backup do FinTrack."

   "receipts_full"
   (str "Os comprovantes já ocupam os 20 MB que cabem no backup. "
        "Remova algum para enviar outro.")

   "invalid_coupon_link"
   (str "O link não é o de um cupom fiscal. "
        "Confira se ele foi copiado inteiro.")

   "unreadable_coupon"
   "O arquivo não tem um cupom fiscal completo. Prefira o XML da nota."

   "tax_office_unavailable"
   (str "O site da Sefaz não mostrou o cupom. Em alguns estados ele pede uma "
        "confirmação: abra o link no computador, salve a página e envie o "
        "arquivo.")

   "too_large"
   "O arquivo é grande demais."

   "goal_completed"
   "A meta já chegou ao alvo."

   "ledger_unavailable"
   "Os lançamentos não puderam ser lidos agora. Tente de novo."

   "service_unavailable"
   "Um dos serviços não respondeu. Tente de novo em instantes."

   "unavailable"
   "O serviço está ocupado. Tente de novo em instantes."})

(def ^:private receipt-field
  "The services name the file of a receipt as if it were a field."
  "receipt")

(defn- refusal
  [{:keys [code fields lines]}]
  (cond
    (seq lines)
    "O arquivo tem problemas, e nada foi gravado."

    (some #{receipt-field} fields)
    "O arquivo não é uma foto (JPEG, PNG ou WebP) nem um PDF."

    :else
    (get code->meaning code unknown-failure)))

(defn explain
  "Says what went wrong.
   - cause: the failure"
  [cause]
  ;; No default: an unknown kind is a defect and must fail.
  (case (:kind cause)
    :refused      (refusal cause)
    :unreachable  unknown-failure
    :unreadable   unknown-failure
    :changed-file
    "O arquivo mudou depois de escolhido. Escolha o arquivo de novo."))

(defn explain-delivery
  "Says why an entry that waits was not taken.
   - cause: the failure"
  [cause]
  (if (and (failure/about-request? cause) (seq (:fields cause)))
    "Recusado: algum campo deixou de valer. Edite e salve para ver qual."
    (explain cause)))
