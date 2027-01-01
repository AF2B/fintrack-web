(ns fintrack.flow.offline-test
  "Writes entries without a network, and sends them once it is back."
  (:require
   [clojure.test :refer [deftest is]]
   [fintrack.testing.sample :as sample]
   [fintrack.testing.site :as site]))

(def ^:private posting "POST /transactions")

(def ^:private accepting
  (merge sample/bare-home (site/gives posting sample/rent)))

(def ^:private refusing
  (merge sample/bare-home (site/refuses posting 409 "month_closed")))

(def ^:private waiting (site/region "Esperando para enviar"))
(def ^:private waiting-cinema (site/in waiting (site/row "Cinema")))
(def ^:private adding (site/dialog "Novo lançamento"))
(def ^:private editing (site/dialog "Editar lançamento guardado"))
(def ^:private rent (site/in (site/region "Lançamentos") (site/row "Aluguel")))
(def ^:private save (site/button "Salvar"))

(def ^:private notice
  (site/text (str "Sem internet. Dá para lançar: o FinTrack guarda neste "
                  "aparelho e envia quando a rede voltar. O resto da tela pode "
                  "estar desatualizado.")))

(defn- fill-in!
  [shown]
  (let [field #(site/in adding (site/field %))]
    (site/click! shown (site/button "Novo lançamento"))
    (site/write! shown (field "Descrição") "Cinema")
    (site/write! shown (field "Valor") "45")
    (site/choose! shown (field "Categoria") "Lazer")
    (site/write! shown (field "Data") "2026-04-20")
    (site/click! shown (site/in adding save))))

(defn- write-offline!
  "Writes an entry right after the network is gone."
  [shown]
  (site/sees shown rent)
  (site/cut-network! shown)
  (fill-in! shown)
  (site/gone shown adding)
  (site/sees shown waiting-cinema))

(deftest a-new-entry-waits-for-the-network
  (let [shown (site/open "/" accepting)]
    (write-offline! shown)
    (site/sees shown notice)
    (site/has shown waiting-cinema
              "− R$ 45,00"
              "Vai ser enviado quando a rede voltar.")
    (site/restore-network! shown)
    (site/gone shown waiting)
    (site/gone shown notice)
    (site/received-only shown
                        posting
                        {:description  "Cinema"
                         :category     "lazer"
                         :direction    "saida"
                         :amount_cents 4500
                         :date         "2026-04-20"
                         :note         ""})))

(deftest the-site-opens-with-what-it-remembers
  (let [shown (site/open "/" accepting)]
    (write-offline! shown)
    (site/open-again! shown "/")
    (site/sees shown waiting-cinema)
    (site/click! shown (site/button "Novo lançamento"))
    (site/sees shown (site/in adding (site/option "Lazer")))
    (site/click! shown (site/in adding (site/button "Cancelar")))
    (site/gone shown adding)
    (site/restore-network! shown)
    (site/gone shown waiting)
    (site/sees shown rent)
    (site/received shown posting {:description "Cinema"})))

(deftest a-refused-entry-is-changed-and-goes-with-the-same-key
  (let [shown (site/open "/" refusing)]
    (write-offline! shown)
    (site/restore-network! shown)
    (site/has shown waiting-cinema "O mês está fechado.")
    (site/answer! shown (site/gives posting sample/rent))
    (site/click! shown (site/in waiting (site/button "Editar Cinema")))
    (site/value shown (site/in editing (site/field "Valor")) "45,00")
    (site/write! shown (site/in editing (site/field "Data")) "2026-05-02")
    (site/click! shown (site/in editing save))
    (site/gone shown editing)
    (site/gone shown waiting)
    (site/received shown posting {:description "Cinema"
                                  :date        "2026-05-02"})
    (let [sent (site/request-keys shown posting)]
      (is (= 2 (count sent)))
      (is (apply = sent)))))

(deftest a-refused-entry-is-sent-again-when-the-person-asks
  (let [shown (site/open "/" refusing)]
    (write-offline! shown)
    (site/restore-network! shown)
    (site/has shown waiting-cinema "O mês está fechado.")
    (site/answer! shown (site/gives posting sample/rent))
    (site/click! shown (site/in waiting (site/button "Enviar agora")))
    (site/gone shown waiting)))

(deftest an-entry-is-discarded-after-a-confirmation
  (let [shown (site/open "/" accepting)]
    (write-offline! shown)
    (site/click! shown (site/in waiting (site/button "Descartar Cinema")))
    (site/click! shown (site/in (site/dialog "Descartar lançamento")
                                (site/button "Descartar")))
    (site/gone shown waiting)
    (site/restore-network! shown)
    (site/gone shown notice)
    (site/untouched shown)))

(defn- session-of
  [email]
  (site/gives "GET /session" (site/json {:email email})))

(deftest what-waits-is-never-sent-by-somebody-else
  (let [shown (site/open "/"
                         (merge accepting (session-of "ana@example.com")))]
    (site/sees shown (site/text "ana@example.com"))
    (write-offline! shown)
    (site/answer! shown (session-of "bia@example.com"))
    (site/restore-network! shown)
    (site/sees shown (site/text "bia@example.com"))
    (site/gone shown waiting)
    (site/untouched shown)))

(deftest the-window-stays-open-when-the-browser-has-no-room
  (let [shown (site/open "/" accepting)]
    (site/sees shown rent)
    (site/fill-storage! shown)
    (site/cut-network! shown)
    (fill-in! shown)
    (site/sees shown (site/in adding (site/alert)))
    (site/value shown
                (site/in adding (site/field "Descrição"))
                "Cinema")))
