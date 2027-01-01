-- | Answers of the services with synthetic data. They come from the files that describe the
-- | contract between the site and the services.
module Test.Sample
  ( Contract
  , accounts
  , allowanceRequest
  , answer
  , bareHome
  , commitments
  , contract
  , coupons
  , emptySheet
  , goal
  , goals
  , goalsWith
  , history
  , home
  , homeWith
  , journal
  , object
  , rent
  , salary
  , sheet
  , sheetWith
  , simulation
  ) where

import Prelude

import Data.Argonaut.Core (Json)
import Data.Argonaut.Core as Json
import Data.Array as Array
import Data.Maybe (fromMaybe, maybe)
import Data.Tuple (Tuple(..))
import Foreign.Object (Object)
import Foreign.Object as Object
import Test.Json (edited, json, list)
import Test.Site (Answers, (:=))

type Contract =
  { accounts :: Object Json
  , commitments :: Object Json
  , coupons :: Object Json
  , goals :: Object Json
  , history :: Object Json
  , home :: Object Json
  , journal :: Object Json
  , simulation :: Object Json
  }

foreign import contract :: Contract

-- | One answer of a file of the contract.
answer :: String -> Object Json -> Json
answer request = fromMaybe Json.jsonNull <<< Object.lookup request

every :: Object Json -> Answers
every known = map (\(Tuple request body) -> request := body) (Object.toUnfoldable known)

-- | The page of entries, with everything that it can show.
home :: Answers
home = every contract.home <> [ "GET /goals" := answer "GET /goals" contract.goals ]

-- | The page of entries with its list only: nothing to spend, to pay soon or to compare with.
bareHome :: Answers
bareHome = home <>
  [ "GET /transactions/upcoming" := json """{ "days": 7, "expenses": [] }"""
  , allowanceRequest := edited """{ "cash_cents": 0, "movements": [] }""" (answer allowanceRequest contract.home)
  , "GET /months/2026-04/changes" := answer "GET /months/2026-03/changes" contract.home
  ]

-- | The page of entries with other ones in its month.
homeWith :: Array Json -> Answers
homeWith entries = bareHome <> [ "GET /transactions?month=2026-04" := sheetWith entries ]

-- | The part of the goals in this month is put aside.
allowanceRequest :: String
allowanceRequest = "GET /transactions/allowance?reserved_cents=15000"

commitments :: Answers
commitments = bareHome <> every contract.commitments

accounts :: Answers
accounts = bareHome <> every contract.accounts

goals :: Answers
goals = bareHome <> every contract.goals

history :: Answers
history = bareHome <> every contract.history

journal :: Answers
journal = bareHome <> every contract.journal

coupons :: Answers
coupons = bareHome <> every contract.coupons

simulation :: Answers
simulation = commitments <> goals <> every contract.simulation

sheet :: Json
sheet = answer "GET /transactions?month=2026-04" contract.home

emptySheet :: Json
emptySheet = answer "GET /transactions?month=2026-03" contract.home

sheetWith :: Array Json -> Json
sheetWith entries = replaced "transactions" (list entries) sheet

goal :: Json
goal = elementAt 0 "goals" everyGoal

goalsWith :: Json -> Json
goalsWith changed = replaced "goals" (list [ changed ]) everyGoal

everyGoal :: Json
everyGoal = answer "GET /goals" contract.goals

-- | An object with one property.
object :: String -> Json -> Json
object name body = Json.fromObject (Object.singleton name body)

replaced :: String -> Json -> Json -> Json
replaced name body original = maybe original (Json.fromObject <<< Object.insert name body) (Json.toObject original)

rent :: Json
rent = elementAt 1 "transactions" sheet

salary :: Json
salary = elementAt 0 "transactions" sheet

elementAt :: Int -> String -> Json -> Json
elementAt position name body = fromMaybe Json.jsonNull do
  known <- Object.lookup name =<< Json.toObject body
  flip Array.index position =<< Json.toArray known
