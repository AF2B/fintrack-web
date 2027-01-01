-- | What every part of the site can reach: the values of the services, and what a person
-- | chose on one page that the others follow.
module FinTrack.Env
  ( AppM
  , Env
  , Queries
  , Selection
  , attempt
  , chooseMonth
  , new
  , retry
  , run
  , selection
  , send
  ) where

import Prelude

import Control.Monad.Except (runExceptT)
import Control.Monad.Reader (ReaderT, asks, runReaderT)
import Data.Array (elem)
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Effect (Effect)
import Effect.Aff (Aff, forkAff)
import Effect.Aff.Class (liftAff)
import Effect.Class (liftEffect)
import FinTrack.Decisions (Decisions)
import FinTrack.Decisions as Decisions
import FinTrack.Memory as Memory
import FinTrack.Outbox (Outbox)
import FinTrack.Outbox as Outbox
import FinTrack.ShoppingList (Kept)
import FinTrack.ShoppingList as ShoppingList
import FinTrack.Server.Accounts (Account, Statement, Transfer)
import FinTrack.Server.Accounts as Accounts
import FinTrack.Server.Allowance (Allowance)
import FinTrack.Server.Allowance as Allowance
import FinTrack.Server.Budgets (Budgets, Usual)
import FinTrack.Server.Budgets as Budgets
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Categories as Categories
import FinTrack.Server.Coupons (Coupon)
import FinTrack.Server.Coupons as Coupons
import FinTrack.Server.Entries (Filter, Found, Sheet, Summary)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Failure (Failure)
import FinTrack.Server.Goals (Contribution, Goals)
import FinTrack.Server.Goals as Goals
import FinTrack.Server.History (History)
import FinTrack.Server.History as History
import FinTrack.Server.Http (Request)
import FinTrack.Server.Inflation (Inflation, MonthlyChange)
import FinTrack.Server.Inflation as Inflation
import FinTrack.Server.Journal (Comparison, Instants, Journal)
import FinTrack.Server.Journal as Journal
import FinTrack.Server.Months (Changes, ForecastMonth, Months, Upcoming)
import FinTrack.Server.Months as Months
import FinTrack.Server.Plans (Plans)
import FinTrack.Server.Plans as Plans
import FinTrack.Server.Prices (Prices)
import FinTrack.Server.Prices as Prices
import FinTrack.Server.Query (Query, Registry)
import FinTrack.Server.Query as Query
import FinTrack.Server.Recurring (Recurring)
import FinTrack.Server.Recurring as Recurring
import FinTrack.Server.Remote (Remote)
import FinTrack.Server.Session (Session)
import FinTrack.Server.Shared (Shared)
import FinTrack.Server.Shared as Shared
import FinTrack.Server.Shopping (Shopping)
import FinTrack.Server.Shopping as Shopping
import FinTrack.Server.Simulation (Scenario, Simulation)
import FinTrack.Server.Simulation as Simulation
import FinTrack.Value.Calendar (Day, Month)
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Id (AccountId, EntryId, GoalId)
import Halogen.Subscription (Emitter)

-- | A program of the site.
type AppM = ReaderT Env Aff

type Env =
  { registry :: Registry
  , queries :: Queries
  , chosenMonth :: Shared (Maybe Month)
  , filter :: Shared Filter -- ^ what the home page looks for
  , decisions :: Shared Decisions
  , shoppingList :: Shared Kept
  , isOffline :: Shared Boolean -- ^ whether the screen shows what the browser remembers
  , outbox :: Shared Outbox
  }

-- | Everything that can be read, each kind with what tells one value from another.
type Queries =
  { accounts :: Query Unit (Array Account)
  , allowance :: Query Cents Allowance
  , budgets :: Query Month Budgets
  , categories :: Query Unit (Array Category)
  , changes :: Query Month Changes
  , comparison :: Query Instants Comparison
  , contributions :: Query GoalId (Array Contribution)
  , coupon :: Query EntryId Coupon
  , forecast :: Query Unit (Array ForecastMonth)
  , found :: Query Filter Found
  , goals :: Query Unit Goals
  , history :: Query Unit History
  , inflation :: Query (Array MonthlyChange) Inflation
  , journal :: Query (Maybe Int) Journal
  , months :: Query Unit Months
  , officialInflation :: Query Unit (Array MonthlyChange)
  , plans :: Query Unit Plans
  , prices :: Query Unit Prices
  , recurring :: Query Unit (Array Recurring)
  , recurringSummary :: Query Unit Summary
  , session :: Query Unit Session
  , sheet :: Query { month :: Month, filter :: Filter } Sheet
  , shopping :: Query Shopping.ShoppingList Shopping
  , simulation :: Query Scenario Simulation
  , statementEntries :: Query { card :: AccountId, closesOn :: Day } Found
  , statements :: Query AccountId (Array Statement)
  , transfers :: Query Unit (Array Transfer)
  , upcoming :: Query Unit Upcoming
  , usual :: Query Month Usual
  }

-- | The month on the screen, among the ones that exist.
type Selection = { month :: Month, current :: Month, months :: Array Month }

new :: Effect Env
new = do
  registry <- Query.newRegistry
  isOffline <- Shared.new false
  queries <- newQueries registry isOffline
  chosenMonth <- Shared.new Nothing
  filter <- Shared.new Entries.everything
  decisions <- Shared.new Decisions.none
  shoppingList <- Shared.new ShoppingList.nobody
  outbox <- Shared.new Outbox.empty
  pure { registry, queries, chosenMonth, filter, decisions, shoppingList, isOffline, outbox }

newQueries :: Registry -> Shared Boolean -> Effect Queries
newQueries registry isOffline = ado
  accounts <- Query.new registry
    (const (Memory.remembered isOffline Memory.Accounts Accounts.accountsCodec Accounts.accounts))
  allowance <- Query.new registry Allowance.allowance
  budgets <- Query.new registry Budgets.budgets
  categories <- Query.new registry
    (const (Memory.remembered isOffline Memory.Categories Categories.categoriesCodec Categories.categories))
  changes <- Query.new registry Months.changes
  comparison <- Query.new registry Journal.compared
  contributions <- Query.new registry Goals.contributions
  coupon <- Query.new registry Coupons.coupon
  forecast <- Query.new registry (const Months.forecast)
  found <- Query.new registry Entries.search
  goals <- Query.new registry (const Goals.goals)
  history <- Query.new registry (const History.history)
  inflation <- Query.new registry Inflation.inflation
  journal <- Query.new registry Journal.journal
  months <- Query.new registry
    (const (Memory.remembered isOffline Memory.Months Months.monthsCodec Months.months))
  officialInflation <- Query.new registry (const Inflation.official)
  plans <- Query.new registry (const Plans.plans)
  prices <- Query.new registry (const Prices.prices)
  recurring <- Query.new registry (const Recurring.recurring)
  recurringSummary <- Query.new registry (const Recurring.summary)
  session <- Query.new registry (const (Memory.rememberedSession isOffline))
  sheet <- Query.new registry Entries.sheet
  shopping <- Query.new registry Shopping.plan
  simulation <- Query.new registry Simulation.simulate
  statementEntries <- Query.new registry Entries.statementEntries
  statements <- Query.new registry Accounts.statements
  transfers <- Query.new registry (const Accounts.transfers)
  upcoming <- Query.new registry (const Months.upcoming)
  usual <- Query.new registry Budgets.usual
  in
    { accounts
    , allowance
    , budgets
    , categories
    , changes
    , comparison
    , contributions
    , coupon
    , forecast
    , found
    , goals
    , history
    , inflation
    , journal
    , months
    , officialInflation
    , plans
    , prices
    , recurring
    , recurringSummary
    , session
    , sheet
    , shopping
    , simulation
    , statementEntries
    , statements
    , transfers
    , upcoming
    , usual
    }

run :: forall value. Env -> AppM value -> Aff value
run env program = runReaderT program env

-- | Sends a change, and reads again what is on the screen: everything there comes from
-- | the same entries. A failed one too, because it may have been recorded before the
-- | answer got lost.
send :: forall value. Request value -> AppM (Either Failure value)
send request = do
  registry <- asks _.registry
  result <- attempt request
  case result of
    Right _ -> liftAff (Query.refresh registry)
    Left _ -> void (liftAff (forkAff (Query.refresh registry)))
  pure result

-- | Asks for something that changes nothing.
attempt :: forall value. Request value -> AppM (Either Failure value)
attempt = liftAff <<< runExceptT

-- | Tries again everything that failed.
retry :: AppM Unit
retry = asks _.registry >>= liftEffect <<< Query.retryFailed

chooseMonth :: Month -> AppM Unit
chooseMonth month = asks _.chosenMonth >>= liftEffect <<< Shared.write (Just month)

-- | The month that a person chose, or the current one when that is gone.
selection :: Env -> Emitter (Remote Selection)
selection env = (map <<< select)
  <$> Shared.watch env.chosenMonth
  <*> Query.watch env.queries.months unit

select :: Maybe Month -> Months -> Selection
select chosen { current, months } = { month, current, months }
  where
  month = case chosen of
    Just known | known `elem` months -> known
    _ -> current
