-- | What a person already put in a goal.
module FinTrack.Page.Goals.Contributions
  ( Output(..)
  , Slot
  , open
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Array as Array
import Data.Maybe (Maybe(..))
import FinTrack.Env (AppM)
import FinTrack.Env as Env
import FinTrack.Server.Goals (Contribution, Goal)
import FinTrack.Server.Goals as Goals
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Confirm (Question)
import FinTrack.Ui.Confirm as Confirm
import FinTrack.Ui.Dialog as Dialog
import FinTrack.Ui.Html (css, maybeHtml)
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Table as Table
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id as Id
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Forms as Forms
import FinTrack.Words.Goals as Words
import Halogen as H
import Halogen.HTML as HH
import Type.Proxy (Proxy(..))

data Output = Closed

type Slot = forall query. H.Slot query Output Unit

type State =
  { goal :: Goal
  , contributions :: Remote (Array Contribution)
  , question :: Maybe Question
  }

data Action
  = Open
  | Receive (Remote (Array Contribution))
  | Retry
  | Ask Question
  | Answered
  | Leave

type Slots = (question :: Confirm.Slot Unit)

type Html = H.ComponentHTML Action Slots AppM

open
  :: forall action slots
   . Goal
  -> (Output -> action)
  -> H.ComponentHTML action (contributions :: Slot | slots) AppM
open = HH.slot (Proxy @"contributions") unit component

component :: forall query. H.Component query Goal Output AppM
component = H.mkComponent
  { initialState: \goal -> { goal, contributions: Loading, question: Nothing }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Open }
  }

handle :: Action -> H.HalogenM State Action Slots Output AppM Unit
handle = case _ of
  Open -> do
    Dialog.open
    { queries } <- H.lift ask
    { goal: { id } } <- H.get
    void (H.subscribe (Receive <$> Query.watch queries.contributions id))
  Receive contributions -> H.modify_ _ { contributions = contributions }
  Retry -> H.lift Env.retry
  Ask question -> H.modify_ _ { question = Just question }
  Answered -> H.modify_ _ { question = Nothing }
  Leave -> Dialog.close *> H.raise Closed

render :: State -> Html
render { goal, contributions, question } = Dialog.view
  { title: Words.contributionsOf goal.name, size: Dialog.Usual, leave: Leave }
  [ Page.loaded Retry contributions \known ->
      [ if Array.null known then Page.empty Words.noContributions else table goal known ]
  , HH.div [ css "buttons" ] [ Button.view (Button.secondary Forms.close Leave) ]
  , maybeHtml question \asked -> Confirm.ask asked (const Answered)
  ]

table :: Goal -> Array Contribution -> Html
table goal = Table.tall (Id.toText <<< _.id)
  [ Table.date (Fields.label Date) \{ date } -> [ HH.text (Calendar.formatDay date) ]
  , Table.number (Fields.label Amount) \{ amount } -> [ HH.text (Cents.format amount) ]
  , Table.actions \contribution -> [ deleteButton goal contribution ]
  ]

deleteButton :: Goal -> Contribution -> Html
deleteButton goal { id, amount, date } = Button.view
  ( (Button.quiet Forms.delete (Ask question))
      { accessible = Words.contributionOf (Cents.format amount) (Calendar.formatDay date) }
  )
  where
  question =
    { title: Words.deleteContributionTitle
    , text: Words.deleteContributionQuestion (Cents.format amount) (Calendar.formatDay date)
    , confirm: Forms.delete
    , change: Env.send (Goals.removeContribution goal.id id)
    }
