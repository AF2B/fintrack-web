(ns fintrack.failure
  "Why a request did not work. A failure is a map with one of the `kinds`. A
   refused one also has what the services said: `:status`, `:code`,
   `:request-id`, `:fields` and `:lines`, the places of a file to fix.")

(def kinds
  "Everything that can go wrong between the site and the services."
  #{;; The services did not accept the request.
    :refused
    ;; The network failed before an answer came.
    :unreachable
    ;; The answer is not the one that the site knows.
    :unreadable
    ;; A file is not the one that the person chose anymore.
    :changed-file})

(def unreachable
  "The failure of a request without a network."
  {:kind :unreachable})

(def unreadable
  "The failure of an answer that the site does not know."
  {:kind :unreadable})

(def changed-file
  "The failure of a file that changed after a person chose it."
  {:kind :changed-file})

(def ^:private first-server-error 500)

(def ^:private refused-for-now
  "The person has to sign in again, may not do this from here, was too slow,
   or asked too much at once."
  #{401 403 408 429})

(defn may-pass?
  "Whether the same request may work in a moment.
   - failure: why it did not work"
  [failure]
  ;; No default: an unknown kind is a defect and must fail.
  (case (:kind failure)
    :refused      (<= first-server-error (:status failure))
    :unreachable  true
    :unreadable   false
    :changed-file false))

(defn unreachable?
  "Whether the network failed.
   - failure: why a request did not work"
  [failure]
  (= :unreachable (:kind failure)))

(defn about-request?
  "Whether the services read the request and refused what it has: sending it
   again as it is changes nothing.
   - failure: why it did not work"
  [failure]
  ;; No default: an unknown kind is a defect and must fail.
  (case (:kind failure)
    :refused      (and (< (:status failure) first-server-error)
                       (not (contains? refused-for-now (:status failure))))
    :unreachable  false
    :unreadable   false
    :changed-file false))
