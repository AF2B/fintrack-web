-- | Offers to create the accounts that only a file knows.
module FinTrack.Page.Home.UnknownAccounts
  ( Output(..)
  , Slot
  , isSameName
  , namesOf
  , offer
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Data.String as String
import FinTrack.Env (AppM)
import FinTrack.Env as Env
import FinTrack.Server.Accounts as Accounts
import FinTrack.Server.Batch (ReviewedEntry)
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Html (css, maybeHtml)
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Progress (Progress(..))
import FinTrack.Ui.Progress as Progress
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (AccountId)
import FinTrack.Words.Batch as Words
import Halogen as H
import Halogen.HTML as HH
import Type.Proxy (Proxy(..))

data Output = Created { name :: String, id :: AccountId }

type Slot = forall query. H.Slot query Output Unit

type State = { names :: Array String, progress :: Progress }

data Action
  = Receive (Array String)
  | Create String

offer
  :: forall action slots
   . Array String -- ^ names of the accounts
  -> (Output -> action)
  -> H.ComponentHTML action (unknownAccounts :: Slot | slots) AppM
offer = HH.slot (Proxy @"unknownAccounts") unit component

-- | The accounts that only the file knows, each one once.
namesOf :: Array ReviewedEntry -> Array String
namesOf = Array.nubByEq isSameName <<< map _.name <<< Array.mapMaybe _.unknownAccount

isSameName :: String -> String -> Boolean
isSameName one other = String.toLower one == String.toLower other

component :: forall query. H.Component query (Array String) Output AppM
component = H.mkComponent
  { initialState: \names -> { names, progress: Idle }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, receive = Just <<< Receive }
  }

handle :: forall slots. Action -> H.HalogenM State Action slots Output AppM Unit
handle = case _ of
  Receive names -> H.modify_ _ { names = names }
  Create name -> do
    let account = { name, initial: Cents.zero, card: Nothing }
    Progress.track (Env.send (Accounts.create account)) \id -> H.raise (Created { name, id })

render :: forall widget. State -> HH.HTML widget Action
render { names, progress } = HH.div [ css "review-unknown" ]
  [ HH.p_ [ HH.text Words.unknownAccounts ]
  , maybeHtml (Progress.failureOf progress) Page.failure
  , HH.div [ css "review-names" ] (map create names)
  ]
  where
  create name = Button.view
    ((Button.secondary (Words.createAccount name) (Create name)) { isDisabled = Progress.isRunning progress })
