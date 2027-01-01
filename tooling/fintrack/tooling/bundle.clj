(ns fintrack.tooling.bundle
  "What the files of the site are, as functions of their contents."
  (:require
   [clojure.string :as str])
  (:import
   (java.security MessageDigest)
   (java.util HexFormat)))

(set! *warn-on-reflection* true)

(def page-path
  "The page that opens at any address."
  "/index.html")

(def worker-path
  "What answers without a network. The browser always asks for this name."
  "/sw.js")

(def ^:private place-of-assets
  "Where the page says what it needs."
  "<!-- assets -->")

(def ^:private digest-length
  "Enough for two versions of a file to never have the same name."
  12)

(defn- digest
  [contents]
  (let [hashing (MessageDigest/getInstance "SHA-256")]
    (run! (fn [^bytes content]
            (.update hashing content))
          contents)
    (.formatHex (HexFormat/of) (.digest hashing))))

(defn utf-8
  "Returns the bytes of a text.
   - text: the text"
  ^bytes [^String text]
  (.getBytes text "UTF-8"))

(defn hashed-path
  "Returns the address of a file whose name changes with what it has, so that a
   browser may keep it forever.
   - title: the name of the file
   - extension: its extension
   - content: its bytes"
  [title
   extension
   content]
  (str "/assets/"
       title
       "-"
       (subs (digest [content]) 0 digest-length)
       "."
       extension))

(defn imported
  "Returns the sheets that the main one is made of, in order.
   - sheet: the text of the main sheet"
  [sheet]
  (map second (re-seq #"@import '\./([^']+)';" sheet)))

(defn smaller
  "Takes out of a sheet what only a person reads.
   - sheet: the text of the sheet"
  [sheet]
  (-> sheet
      (str/replace #"(?s)/\*.*?\*/" "")
      (str/replace #"\s*\n\s*" "\n")
      str/trim))

(defn with-fonts-of-site
  "Points a sheet of the design system to the fonts of the site.
   - sheet: the text of the sheet"
  [sheet]
  (str/replace sheet "./fonts/" "/fonts/"))

(defn page
  "Returns the page with the addresses of what it needs.
   - template: the text of the page
   - styles: the address of each sheet, in order
   - script: the address of the program"
  [template
   styles
   script]
  (str/replace template
               place-of-assets
               (str/join "\n    "
                         (conj (mapv #(format "<link rel=\"stylesheet\" href=\"%s\" />"
                                              %)
                                     styles)
                               (format "<script defer src=\"%s\"></script>"
                                       script)))))

(defn worker
  "Returns the service worker with the version of the site, which changes with
   any file, and with the list of what the site needs to open.
   - program: the text of the worker
   - path->content: the bytes of every other file, by its address"
  [program path->content]
  (let [sorted  (into (sorted-map) path->content)
        listed  (remove #{page-path} (keys sorted))
        version (digest (mapcat (fn [[path content]]
                                  [(utf-8 path) content])
                                sorted))]
    (format "const SITE = {\"version\":\"%s\",\"files\":[%s]}\n\n%s"
            version
            (str/join "," (map pr-str listed))
            program)))
