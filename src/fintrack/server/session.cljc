(ns fintrack.server.session
  "Who is using the site, and the backup of everything that they have."
  (:require
   [fintrack.codec :as codec]
   [fintrack.http :as http]))

(def session
  "The person. The `:email` is empty when the site has a single one. It is
   `:shared` when several people use the same data."
  (codec/object {:email  codec/text
                 :shared (codec/or-else codec/flag false)}))

(def reading
  "Reads who the person is."
  (http/reading "/session" session))

(def backup-path
  "Where the backup is."
  "/backup")

(defn restoring
  "Replaces everything with what a file has: all of it, or none. The answer has
   the `:skipped-drafts`, how many unfinished entries of an old backup were
   left out.
   - file: the file"
  [file]
  (assoc (http/reading backup-path
                       (codec/object {:skipped-drafts codec/whole}))
         :method :put
         :file file))
