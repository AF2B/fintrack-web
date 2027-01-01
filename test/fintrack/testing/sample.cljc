(ns fintrack.testing.sample
  "Answers of the services with synthetic data. They come from the files that
   describe the contract between the site and the services."
  (:require
   [fintrack.testing.contract :as contract]
   [fintrack.testing.site :as site]))

(def contract
  "The answers of each file of the contract, by the request."
  {:accounts    (contract/read-json (contract/file "accounts"))
   :commitments (contract/read-json (contract/file "commitments"))
   :coupons     (contract/read-json (contract/file "coupons"))
   :goals       (contract/read-json (contract/file "goals"))
   :history     (contract/read-json (contract/file "history"))
   :home        (contract/read-json (contract/file "home"))
   :journal     (contract/read-json (contract/file "journal"))
   :simulation  (contract/read-json (contract/file "simulation"))})

(defn answer
  "Returns one answer of a file of the contract.
   - group: the file
   - request: the request"
  [group request]
  (get-in contract [group request]))

(defn- every-answer
  [group]
  (into {}
        (map (fn [[request body]]
               (site/gives request body)))
        (contract group)))

(defn edited
  "Changes some properties of an object.
   - original: the object
   - changes: the changes, with keywords as keys"
  [original changes]
  (merge original (site/json changes)))

(def allowance-request
  "The part of the goals in this month is put aside."
  "GET /transactions/allowance?reserved_cents=15000")

(def april-request
  "The entries of the month that opens first."
  "GET /transactions?month=2026-04")

(def april
  "The entries of the month that opens first."
  (answer :home april-request))

(def march
  "A month without entries."
  (answer :home "GET /transactions?month=2026-03"))

(def salary
  "An income of April."
  (get-in april ["transactions" 0]))

(def rent
  "An expense of April."
  (get-in april ["transactions" 1]))

(defn sheet-with
  "Returns April with other entries.
   - entries: the entries"
  [entries]
  (assoc april "transactions" entries))

(def home
  "The page of entries, with everything that it can show."
  (merge (every-answer :home)
         (site/gives "GET /goals" (answer :goals "GET /goals"))))

(def bare-home
  "The page of entries with its list only: nothing to spend, to pay soon or to
   compare with."
  (merge home
         (site/gives "GET /transactions/upcoming"
                     (site/json {:days     7
                                 :expenses []}))
         (site/gives allowance-request
                     (edited (answer :home allowance-request)
                             {:cash_cents 0
                              :movements  []}))
         (site/gives "GET /months/2026-04/changes"
                     (answer :home "GET /months/2026-03/changes"))))

(defn home-with
  "Returns the page of entries with other ones in its month.
   - entries: the entries"
  [& entries]
  (merge bare-home
         (site/gives april-request (sheet-with (vec entries)))))

(def commitments
  "The page of commitments."
  (merge bare-home (every-answer :commitments)))

(def accounts
  "The page of accounts."
  (merge bare-home (every-answer :accounts)))

(def goals
  "The page of goals."
  (merge bare-home (every-answer :goals)))

(def history
  "The page of the history."
  (merge bare-home (every-answer :history)))

(def journal
  "The page of changes."
  (merge bare-home (every-answer :journal)))

(def coupons
  "The page of prices, and the reading of coupons."
  (merge bare-home (every-answer :coupons)))

(def simulation
  "The page of decisions."
  (merge commitments goals (every-answer :simulation)))

(def goal
  "The goal of the sample."
  (get-in contract [:goals "GET /goals" "goals" 0]))

(defn goals-with
  "Returns the page of goals with some changes in its goal.
   - changes: the changes"
  [changes]
  (merge goals
         (site/gives "GET /goals"
                     (assoc (answer :goals "GET /goals")
                            "goals"
                            [(edited goal changes)]))))
