(ns fintrack.flow.journal-test
  "Goes back in time: a month on another day, and actions that are undone."
  (:require
   [clojure.test :refer [deftest]]
   [fintrack.testing.sample :as sample]
   [fintrack.testing.site :as site]))

(def ^:private address "/alteracoes")
(def ^:private reading "GET /transactions/journal")

(def ^:private month (site/region "O mês em outro dia"))
(def ^:private actions (site/region "Ações"))
(def ^:private on (site/in month (site/field "Como estava em")))
(def ^:private compare-with (site/in month (site/field "Comparar com")))
(def ^:private question (site/dialog "Desfazer ação"))
(def ^:private undo (site/button "Desfazer"))
(def ^:private no-actions
  (site/in actions (site/text "Nenhuma alteração guardada ainda.")))

(defn- written
  [text]
  (site/in month (site/text text)))

(defn- action
  [called]
  (site/in actions (site/row called)))

(defn- undoing
  [id]
  (str "POST /transactions/journal/" id "/undo"))

(deftest a-month-is-shown-as-it-was
  (let [shown (site/open address sample/journal)]
    (site/write! shown on "2026-04-10")
    (site/has shown (site/in month (site/row "Saldo"))
              "-R$ 50,00" "R$ 3.500,00")
    (site/sees shown (written "Mercado, 08/04/2026, − R$ 50,00: excluído"))
    (site/sees shown (written "Os lançamentos em 10/04/2026: 1"))
    (site/write! shown compare-with "2026-04-11")
    (site/sees shown (written "Em 11/04/2026"))
    (site/sees shown (written (str "Nenhum lançamento deste mês mudou entre "
                                   "os dois momentos.")))
    (site/untouched shown)))

(deftest a-day-that-cannot-be-shown-is-explained
  (let [shown (site/open address sample/journal)]
    (site/write! shown on "2025-12-31")
    (site/sees shown (written (str "As alterações são guardadas desde "
                                   "01/01/2026. Escolha esse dia ou um depois "
                                   "dele.")))
    (site/write! shown on "")
    (site/sees shown (written "Escolha um dia."))
    (site/write! shown on "2026-04-10")
    (site/write! shown compare-with "2026-04-09")
    (site/sees shown (written "O segundo dia vem antes do primeiro."))))

(deftest each-action-tells-what-it-did
  (let [shown (site/open address sample/journal)]
    (site/has shown (action "12/04/2026")
              "1 lançamento alterado"
              (str "valor de − R$ 1.400,00 para − R$ 1.500,00; nota de vazio "
                   "para casa"))
    (site/has-not shown (action "12/04/2026") "categoria")
    (site/has shown (action "11/04/2026")
              "2 lançamentos excluídos"
              "E mais 1.")
    (site/has shown (action "05/04/2026") "criado")))

(deftest an-action-is-undone-once-the-person-agrees
  (let [request (undoing "act-2")
        shown   (site/open address
                           (merge sample/journal (site/accepts request)))]
    (site/click! shown (site/in (action "11/04/2026") undo))
    (site/has shown question
              (str "O comprovante e o cupom de um lançamento excluído há mais "
                   "de 10 minutos não voltam."))
    (site/untouched shown)
    (site/answer! shown (site/gives reading
                                    (sample/edited
                                     (sample/answer :journal reading)
                                     {:actions []})))
    (site/click! shown (site/in question undo))
    (site/gone shown question)
    (site/received shown request nil)
    (site/sees shown no-actions)))

(deftest only-the-last-action-of-an-entry-is-undone
  (let [shown (site/open address
                         (merge sample/journal
                                (site/refuses (undoing "act-3")
                                              409
                                              "changed_since")))]
    (site/sees shown (action "05/04/2026"))
    (site/gone shown (site/in (action "05/04/2026") undo))
    (site/click! shown (site/in (action "12/04/2026") undo))
    (site/click! shown (site/in question undo))
    (site/has shown
              (site/in question (site/alert))
              "Uma ação mais nova mexeu nos mesmos lançamentos.")))

(deftest the-older-actions-are-on-other-pages
  (let [shown (site/open address sample/journal)
        older (site/in actions (site/button "Mais antigas"))]
    (site/click! shown older)
    (site/sees shown no-actions)
    (site/gone shown older)
    (site/click! shown
                 (site/in actions (site/button "Voltar às mais recentes")))
    (site/sees shown (action "12/04/2026"))))
