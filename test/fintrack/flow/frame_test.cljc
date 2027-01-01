(ns fintrack.flow.frame-test
  "What is around every page."
  (:require
   [clojure.test :refer [deftest is testing]]
   [fintrack.program :as program]
   [fintrack.route :as route]
   [fintrack.testing.sample :as sample]
   [fintrack.testing.site :as site]))

(def ^:private menu (site/navigation "Páginas"))

(deftest every-page-is-described
  (is (= (set route/pages) (set (keys program/page->description)))))

(deftest the-logo-goes-to-the-first-page
  (doseq [page route/pages]
    (testing page
      (let [shown (site/open (route/path-of page) {})]
        (site/attribute shown (site/link "BORBA.") :href "/")))))

(deftest the-menu-marks-the-current-page
  (let [shown (site/open "/metas" {})]
    (is (= (map route/name-of route/pages)
           (site/names shown (site/in menu (site/link)))))
    (site/attribute shown (site/in menu (site/link "Metas"))
                    :aria-current "page")
    (site/attribute shown (site/in menu (site/link "Planilha"))
                    :aria-current nil)))

(deftest the-tab-is-named-after-the-page
  (let [shown (site/open "/" (merge sample/accounts sample/home))]
    (doseq [page (reverse route/pages)]
      (testing page
        (site/click! shown (site/in menu (site/link (route/name-of page))))
        (site/sees shown (site/heading (route/name-of page)))
        (is (= (str (route/name-of page) " · FinTrack")
               (site/title shown)))))))

(deftest an-address-that-does-not-exist-is-explained
  (let [shown (site/open "/nada" {})]
    (site/sees shown (site/heading "Página não encontrada"))
    (site/attribute shown (site/link "Voltar ao início") :href "/")
    (is (= "Página não encontrada · FinTrack" (site/title shown)))))

(deftest who-is-signed-in-can-leave
  (let [shown (site/open "/"
                         (site/gives "GET /session"
                                     (site/json {:email "ana@example.com"})))]
    (site/sees shown (site/text "ana@example.com"))
    (site/attribute shown (site/link "Sair") :href "/oauth2/sign_out")))

(deftest a-family-knows-that-it-shares-the-data
  (let [shown (site/open "/ajustes"
                         (site/gives "GET /session"
                                     (site/json {:email  "ana@example.com"
                                                 :shared true})))]
    (site/sees shown (site/text "Conta da família"))
    (site/sees shown (site/text (str "Esta é a conta da família. Apagar ou "
                                     "restaurar aqui muda os dados de "
                                     "todos.")))))

(deftest nobody-is-shown-without-a-login
  (let [shown (site/open "/" sample/home)]
    (site/has shown (site/heading "Planilha") "Planilha")
    (site/gone shown (site/link "Sair"))))
