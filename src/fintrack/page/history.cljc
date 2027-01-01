(ns fintrack.page.history
  "The closed months and the imported files, one beside the other."
  (:require
   [fintrack.page.history.tables :as tables]
   [fintrack.server.history :as history]
   [fintrack.state.query :as query]
   [fintrack.state.window :as window]
   [fintrack.ui.button :as button]
   [fintrack.ui.chart :as chart]
   [fintrack.ui.download :as download]
   [fintrack.ui.figures :as figures]
   [fintrack.ui.files :as files]
   [fintrack.ui.page :as page]
   [fintrack.ui.words :as words]
   [fintrack.value.calendar :as calendar]
   [fintrack.value.cents :as cents]))

(def ^:private queries
  {:categories [:categories]
   :history    [:history]})

(def ^:private importing
  {:kind      :upload
   :title     "Importar lançamentos"
   :note      (str "OFX, Excel, LibreOffice ou CSV, do banco ou feito por "
                   "você. Uma planilha só precisa de uma coluna de data e uma "
                   "de valor; se tiver uma coluna Conta, cada lançamento entra "
                   "na conta com esse nome e conta no saldo dela. Os "
                   "lançamentos entram só no histórico; para gravar nos meses "
                   "em aberto, use “Importar extrato”, na Planilha. Um arquivo "
                   "com o nome de outro já importado toma o lugar dele. Se um "
                   "arquivo tiver problema, nenhum é gravado.")
   :accept    files/statement
   :multiple? true
   :sending   [:history/import]})

(def ^:private clearing
  {:kind    :question
   :title   "Limpar histórico"
   :text    (str "Apagar todos os meses fechados e arquivos importados, com os "
                 "seus lançamentos? Não dá para desfazer.")
   :confirm "Apagar tudo"
   :request history/clearing})

(defn- accumulated-line
  [months]
  {:label  "Saldo acumulado"
   :moment words/month
   :points (mapv (fn [{:keys [month accumulated-cents]}]
                   {:position     (calendar/position (calendar/first-day month))
                    :amount-cents accumulated-cents
                    :label        (calendar/display-short-month month)})
                 months)})

(defn- totals
  [{:keys [summary]
    :as   known}]
  (let [{:keys [balance-cents income-cents expense-cents]} summary]
    (figures/row "Total do histórico"
                 ["Saldo" (cents/display balance-cents)]
                 ["Entradas" (cents/display income-cents)]
                 ["Saídas" (cents/display expense-cents)]
                 ["Lançamentos" (str (:count known))])))

(defn- comparison
  [state {:keys [categories history]}]
  (let [{:keys [months years spending archives]} history]
    (list
     (totals history)
     (page/panel {:title "Saldo acumulado"}
                 (chart/view state :accumulated (accumulated-line months)))
     (page/panel {:title "Mês a mês"} (tables/months months))
     (when (next years)
       (page/panel {:title "Ano a ano"} (tables/years years)))
     (when (seq spending)
       (list
        (page/panel {:title "Gastos por categoria"}
                    (figures/bars nil
                                  (figures/spending-bars categories spending)))
        (page/panel {:title "Gastos por categoria, mês a mês"}
                    (tables/spending-by-month categories history))))
     (page/panel {:title   "Períodos arquivados"
                  :actions [(button/view {:kind   :danger
                                          :label  "Limpar histórico"
                                          :action [:window/open clearing]})]}
                 (tables/archives archives)))))

(defn- view
  [state]
  (list
   (page/heading "Histórico"
                 (button/secondary words/import-sheet [:window/open importing])
                 (download/view state {:label words/export-sheet
                                       :path  history/file-path
                                       :name  "historico.xlsx"})
                 (download/view state {:label words/report
                                       :path  history/report-path
                                       :name  "fintrack-historico.pdf"}))
   (page/loaded
    (query/all state queries)
    (fn [known]
      (if (empty? (get-in known [:history :archives]))
        (page/nothing
         "Feche um mês ou importe um arquivo para comparar os períodos.")
        (comparison state known))))))

(def page
  "The description of the page."
  {:needs (constantly (vals queries))
   :view  view})

(def handlers
  "What the page does for each action."
  {:history/import (fn [state id chosen]
                     (window/submit state
                                    {:id id}
                                    (history/importing chosen)))})
