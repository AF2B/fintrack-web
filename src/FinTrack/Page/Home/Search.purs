-- | The entries of every month that match a filter.
module FinTrack.Page.Home.Search
  ( Input
  , Output(..)
  , Slot
  , open
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Maybe (Maybe(..))
import FinTrack.Env (AppM)
import FinTrack.Env as Env
import FinTrack.Part.FoundEntries as FoundEntries
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Entries (Filter, Found)
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Dialog as Dialog
import FinTrack.Ui.Html (css)
import FinTrack.Ui.Page as Page
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Words.Entries as Words
import FinTrack.Words.Forms as Forms
import Halogen as H
import Halogen.HTML as HH
import Type.Proxy (Proxy(..))

type Input = { filter :: Filter, categories :: Array Category }

data Output = Closed

type Slot = forall query. H.Slot query Output Unit

type State = { input :: Input, found :: Remote Found }

data Action
  = Open
  | Receive (Remote Found)
  | Retry
  | OpenMonth Day
  | Leave

open
  :: forall action slots
   . Input
  -> (Output -> action)
  -> H.ComponentHTML action (search :: Slot | slots) AppM
open = HH.slot (Proxy @"search") unit component

component :: forall query. H.Component query Input Output AppM
component = H.mkComponent
  { initialState: \input -> { input, found: Loading }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Open }
  }

handle :: forall slots. Action -> H.HalogenM State Action slots Output AppM Unit
handle = case _ of
  Open -> do
    Dialog.open
    { queries } <- H.lift ask
    { input: { filter } } <- H.get
    let everyDay = filter { from = Nothing, to = Nothing }
    void (H.subscribe (Receive <$> Query.watch queries.found everyDay))
  Receive found -> H.modify_ _ { found = found }
  Retry -> H.lift Env.retry
  OpenMonth day -> do
    handle Leave
    H.lift (Env.chooseMonth (Calendar.monthOf day))
  Leave -> Dialog.close *> H.raise Closed

render :: forall widget. State -> HH.HTML widget Action
render { input: { categories }, found } = Dialog.view
  { title: Words.found, size: Dialog.Wide, leave: Leave }
  [ Page.loaded Retry found \known ->
      [ if known.count == 0 then Page.empty Words.foundNothing
        else FoundEntries.view { label: Words.found, categories, openMonth: Just OpenMonth } known
      ]
  , HH.div [ css "buttons" ] [ Button.view (Button.secondary Forms.close Leave) ]
  ]
