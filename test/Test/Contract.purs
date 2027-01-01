-- | The site reads every answer that the services give, and writes the same back. The files
-- | of the folder `contract` are what both sides agree on.
module Test.Contract (spec) where

import Prelude

import Data.Argonaut.Core (Json)
import Data.Argonaut.Core as Json
import Data.Codec.Argonaut (JsonCodec, printJsonDecodeError)
import Data.Codec.Argonaut as Codec
import Data.Either (Either(..))
import Data.Foldable (for_)
import Effect.Aff (Aff)
import FinTrack.Server.Accounts as Accounts
import FinTrack.Server.Allowance as Allowance
import FinTrack.Server.Batch as Batch
import FinTrack.Server.Budgets as Budgets
import FinTrack.Server.Categories as Categories
import FinTrack.Server.Coupons as Coupons
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Goals as Goals
import FinTrack.Server.History as History
import FinTrack.Server.Inflation as Inflation
import FinTrack.Server.Journal as Journal
import FinTrack.Server.Months as Months
import FinTrack.Server.Plans as Plans
import FinTrack.Server.Prices as Prices
import FinTrack.Server.Recurring as Recurring
import FinTrack.Server.Session as Session
import FinTrack.Server.Shopping as Shopping
import FinTrack.Server.Simulation as Simulation
import Foreign.Object (Object)
import Test.Json (includes, json)
import Test.Sample (allowanceRequest, answer, contract)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail)

spec :: Spec Unit
spec = describe "contract" do
  it "of the page of entries" do
    agree contract.home "GET /months" Months.monthsCodec
    agree contract.home "GET /categories" Categories.categoriesCodec
    agree contract.home "GET /transactions?month=2026-04" Entries.sheetCodec
    agree contract.home allowanceRequest Allowance.allowanceCodec
    agree contract.home "GET /transactions/upcoming" Months.upcomingCodec
    agree contract.home "GET /months/2026-04/changes" Months.changesCodec
    agree contract.home "GET /budgets/2026-04" Budgets.budgetsCodec
    agree contract.home "GET /transactions/search?search=alu" Entries.foundCodec
    agree contract.home "POST /transactions/review" Batch.reviewCodec
    agree contract.home "GET /session" Session.sessionCodec

  it "of what is to pay" do
    agree contract.commitments "GET /installment-plans" Plans.plansCodec
    agree contract.commitments "GET /recurring" Recurring.recurringCodec
    agree contract.commitments "GET /recurring/summary" Entries.summaryCodec
    agree contract.commitments "GET /months/forecast" Months.forecastCodec

  it "of accounts, goals, history, coupons and decisions" do
    agree contract.accounts "GET /accounts" Accounts.accountsCodec
    agree contract.accounts "GET /transfers" Accounts.transfersCodec
    agree contract.accounts "GET /accounts/card/statements" Accounts.statementsCodec
    agree contract.goals "GET /goals" Goals.goalsCodec
    agree contract.goals "GET /goals/trip/contributions" Goals.contributionsCodec
    agree contract.goals "GET /budgets/2026-04/usual" Budgets.usualCodec
    agree contract.history "GET /archives" History.historyCodec
    agree contract.coupons "POST /coupons/link" Coupons.couponCodec
    agree contract.coupons "GET /transactions/prices" Prices.pricesCodec
    agree contract.coupons "GET /coupons/official-inflation" Inflation.officialCodec
    agree contract.coupons "POST /transactions/inflation" Inflation.inflationCodec
    agree contract.coupons "POST /transactions/shopping" Shopping.shoppingCodec
    agree contract.journal "GET /transactions/journal" Journal.journalCodec
    agree contract.journal oneDay Journal.comparisonCodec
    agree contract.simulation "POST /months/simulation" Simulation.simulationCodec

  it "refuses an answer without a value, or with an unknown code" $
    for_ broken \text -> case Codec.decode Entries.sheetCodec (json text) of
      Left _ -> pure unit
      Right _ -> fail ("read " <> text)
  where
  oneDay = "GET /transactions/journal/month?month=2026-04&on=2026-04-10"
  broken = [ "null", "{}", """{ "month": "2026-13" }""", "[]" ]

-- | Reads an answer and writes it back. What is written is in the original, which may have
-- | more: the site does not read everything that the services know.
agree :: forall value. Object Json -> String -> JsonCodec value -> Aff Unit
agree known request codec = case Codec.decode codec original of
  Left problem -> fail (request <> ": " <> printJsonDecodeError problem)
  Right value -> unless (includes (Codec.encode codec value) original) $
    fail (request <> ": wrote " <> Json.stringify (Codec.encode codec value))
  where
  original = answer request known
