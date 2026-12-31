-- | The drawings of a month.
module FinTrack.Page.Charts
  ( component
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Array as Array
import Data.Maybe (Maybe(..))
import FinTrack.Env (AppM, Env, Selection)
import FinTrack.Env as Env
import FinTrack.Part.Months as Months
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Entries (Sheet, Summary)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Live as Live
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Ui.Figures (Bar)
import FinTrack.Ui.Figures as Figures
import FinTrack.Ui.LineChart as LineChart
import FinTrack.Ui.Page as Page
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Share as Share
import FinTrack.Words.Charts as Words
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Home as Home
import Halogen as H
import Halogen.Subscription (Emitter)

type Shown =
  { selection :: Remote Selection
  , categories :: Remote (Array Category)
  , sheet :: Remote Sheet
  }

type State = Shown

data Action
  = Follow
  | Receive Shown
  | Retry
  | ChooseMonth String

type Slots = (lineChart :: LineChart.Slot)

type Html = H.ComponentHTML Action Slots AppM

component :: forall query. H.Component query Unit Void AppM
component = H.mkComponent
  { initialState: \_ -> { selection: Loading, categories: Loading, sheet: Loading }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Follow }
  }

live :: Env -> Emitter Shown
live env@{ queries } = ado
  selection <- Env.selection env
  categories <- Query.watch queries.categories unit
  sheet <- Live.whenLoaded (Env.selection env) \{ month } ->
    Query.watch queries.sheet { month, filter: Entries.everything }
  in { selection, categories, sheet }

handle :: Action -> H.HalogenM State Action Slots Void AppM Unit
handle = case _ of
  Follow -> do
    env <- H.lift ask
    void (H.subscribe (Receive <$> live env))
  Receive shown -> H.put shown
  Retry -> H.lift Env.retry
  ChooseMonth code -> Months.chosen code

render :: State -> Html
render { selection, categories, sheet } = Page.loaded Retry selection \chosen ->
  [ Page.title Words.title [ Months.picker ChooseMonth chosen ]
  , Page.loaded Retry ({ categories: _, sheet: _ } <$> categories <*> sheet) \known ->
      if known.sheet.count == 0 then [ Page.empty Words.empty ]
      else charts known.categories known.sheet
  ]

charts :: Array Category -> Sheet -> Array Html
charts categories { balance, spending, summary } =
  [ Page.panel { title: Words.balance, actions: [] }
      [ LineChart.draw
          { label: Home.balance
          , moment: Fields.label Date
          , points: map balancePoint balance
          , before: Nothing
          }
      ]
  , Page.panel { title: Words.spending, actions: [] }
      [ if Array.null spending then Page.empty Home.noSpending
        else Figures.bars (Figures.spendingBars categories spending)
      ]
  , Page.panel { title: Words.flow, actions: [] } [ Figures.bars (flowBars summary) ]
  ]
  where
  balancePoint point =
    { position: Calendar.position point.date
    , amount: point.balance
    , label: Calendar.formatDay point.date
    }

flowBars :: Summary -> Array (Bar String)
flowBars { income, expense } = [ bar Home.income income, bar Home.expense expense ]
  where
  bar label amount =
    { key: label
    , label
    , value: Cents.format amount
    , share: Share.ofLargest (max income expense) amount
    , isOver: false
    }
