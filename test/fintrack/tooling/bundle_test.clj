(ns fintrack.tooling.bundle-test
  (:require
   [clojure.data.json :as json]
   [clojure.string :as str]
   [clojure.test :refer [deftest is testing]]
   [fintrack.tooling.bundle :as bundle]))

(defn- hashed
  [text]
  (bundle/hashed-path "main" "js" (bundle/utf-8 text)))

(deftest a-name-changes-with-the-content
  (is (re-matches #"/assets/main-[0-9a-f]{12}\.js" (hashed "one")))
  (is (= (hashed "one") (hashed "one")))
  (is (not= (hashed "one") (hashed "two"))))

(deftest a-sheet-is-made-of-others-in-order
  (is (= ["base.css" "line-chart.css"]
         (bundle/imported (str "@import './base.css';\n"
                               "@import './line-chart.css';")))))

(deftest what-only-a-person-reads-goes-away
  (is (= ".a {\ncolor: var(--b);\n}\n.c {\nmargin: 0 1px;\n}"
         (bundle/smaller (str "/* A note\n   of two lines. */\n.a {\n"
                              "  color: var(--b);\n}\n\n.c {\n"
                              "  margin: 0 1px; /* Why. */\n}\n")))))

(deftest the-page-names-what-it-needs
  (is (= (str "<head>\n"
              "    <link rel=\"stylesheet\" href=\"/a.css\" />\n"
              "    <link rel=\"stylesheet\" href=\"/b.css\" />\n"
              "    <script defer src=\"/c.js\"></script>\n"
              "</head>")
         (bundle/page "<head>\n    <!-- assets -->\n</head>"
                      ["/a.css" "/b.css"]
                      "/c.js"))))

(defn- site-of
  [files]
  (let [written (bundle/worker "run()" (update-vals files bundle/utf-8))
        [line]  (str/split-lines written)]
    (is (str/ends-with? written "\n\nrun()"))
    (json/read-str (str/replace line "const SITE = " ""))))

(deftest the-worker-knows-every-file
  (let [files {"/index.html"      "page"
               "/fonts/Inter.ttf" "font"
               "/assets/main.js"  "program"}
        site  (site-of files)]
    (is (= ["/assets/main.js" "/fonts/Inter.ttf"] (get site "files")))
    (testing "its version changes with any of them"
      (is (= site (site-of files)))
      (doseq [path (keys files)]
        (is (not= (get site "version")
                  (get (site-of (assoc files path "other")) "version")))))))
