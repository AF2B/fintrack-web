(ns fintrack.contract-test
  "The site reads every answer that the services give, and writes the same back.
   The files of the folder `contract` are what both sides agree on."
  (:require
   [clojure.test :refer [deftest is testing]]
   [fintrack.codec :as codec]
   [fintrack.server.accounts :as accounts]
   [fintrack.server.allowance :as allowance]
   [fintrack.server.attachments :as attachments]
   [fintrack.server.budgets :as budgets]
   [fintrack.server.categories :as categories]
   [fintrack.server.entries :as entries]
   [fintrack.server.goals :as goals]
   [fintrack.server.history :as history]
   [fintrack.server.journal :as journal]
   [fintrack.server.months :as months]
   [fintrack.server.plans :as plans]
   [fintrack.server.prices :as prices]
   [fintrack.server.recurring :as recurring]
   [fintrack.server.session :as session]
   [fintrack.server.simulation :as simulation]
   [fintrack.testing.contract :as contract]))

(def ^:private home
  (contract/read-json (contract/file "home")))

(def ^:private commitments
  (contract/read-json (contract/file "commitments")))

(def ^:private coupons
  (contract/read-json (contract/file "coupons")))

(defn- within?
  "Whether everything that was written is in the original, which may have more:
   the site does not read everything that the services know."
  [written original]
  (cond
    (map? written)
    (and (map? original)
         (every? (fn [[property value]]
                   (within? value (get original property)))
                 written))

    (sequential? written)
    (and (sequential? original)
         (= (count written) (count original))
         (every? true? (map within? written original)))

    (nil? original)
    (contains? #{nil false 0} written)

    :else
    (= written original)))

(defn- agree
  [answers request codec]
  (testing request
    (let [original (get answers request)
          value    (codec/decode codec original)]
      (is (some? original))
      (is (not (codec/invalid? value)))
      (is (within? (codec/encode codec value) original)))))

(deftest the-page-of-entries
  (agree home "GET /months" months/months)
  (agree home "GET /categories" categories/categories)
  (agree home "GET /transactions?month=2026-04" entries/sheet)
  (agree home
         "GET /transactions/allowance?reserved_cents=15000"
         allowance/allowance)
  (agree home "GET /transactions/upcoming" months/upcoming)
  (agree home "GET /months/2026-04/changes" months/changes)
  (agree home "GET /budgets/2026-04" budgets/budgets)
  (agree home "GET /transactions/search?search=alu" entries/found)
  (agree home "POST /transactions/review" entries/review)
  (agree home
         "GET /categories/suggestion?description=Cinema"
         categories/suggestion)
  (agree home "GET /session" session/session))

(deftest what-is-to-pay
  (agree commitments "GET /installment-plans" plans/plans)
  (agree commitments "GET /recurring" recurring/recurring)
  (agree commitments "GET /recurring/summary" entries/summary)
  (agree commitments "GET /months/forecast" months/forecast))

(deftest accounts-goals-and-history
  (let [known (contract/read-json (contract/file "accounts"))]
    (agree known "GET /accounts" accounts/accounts)
    (agree known "GET /transfers" accounts/transfers)
    (agree known "GET /accounts/card/statements" accounts/statements))
  (let [known (contract/read-json (contract/file "goals"))]
    (agree known "GET /goals" goals/goals)
    (agree known "GET /goals/trip/contributions" goals/contributions)
    (agree known "GET /budgets/2026-04/usual" budgets/usual))
  (let [known (contract/read-json (contract/file "history"))]
    (agree known "GET /archives" history/history)))

(deftest coupons-and-prices
  (agree coupons "POST /coupons/link" attachments/coupon)
  (agree coupons "GET /transactions/prices" prices/prices)
  (agree coupons "GET /coupons/official-inflation" prices/official)
  (agree coupons "POST /transactions/inflation" prices/inflation)
  (agree coupons "POST /transactions/shopping" prices/shopping))

(deftest what-changed-and-what-would-change
  (let [known (contract/read-json (contract/file "journal"))]
    (agree known "GET /transactions/journal" journal/journal)
    (agree known
           "GET /transactions/journal/month?month=2026-04&on=2026-04-10"
           journal/comparison))
  (let [known (contract/read-json (contract/file "simulation"))]
    (agree known "POST /months/simulation" simulation/simulation)))

(deftest an-answer-without-a-value-is-refused
  (doseq [broken [nil {} {"month" "2026-13"} [] "text" 7]]
    (is (codec/invalid? (codec/decode entries/sheet broken))
        (pr-str broken))))
