-- | The entries of a statement of a card.
module FinTrack.Page.Accounts.StatementEntries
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
import FinTrack.Server.Entries (Found)
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Dialog as Dialog
import FinTrack.Ui.Html (css)
import FinTrack.Ui.Page as Page
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Id (AccountId)
import FinTrack.Words.Accounts as Words
import FinTrack.Words.Forms as Forms
import Halogen as H
import Halogen.HTML as HH
import Type.Proxy (Proxy(..))

type Input = { card :: AccountId, closesOn :: Day, dueOn :: Day }

data Output = Closed

type Slot = forall query. H.Slot query Output Unit

type Shown = { categories :: Array Category, found :: Found }

type State = { input :: Input, shown :: Remote Shown }

data Action
  = Open
  | Receive (Remote Shown)
  | Retry
  | Leave

open
  :: forall action slots
   . Input
  -> (Output -> action)
  -> H.ComponentHTML action (statementEntries :: Slot | slots) AppM
open = HH.slot (Proxy @"statementEntries") unit component

component :: forall query. H.Component query Input Output AppM
component = H.mkComponent
  { initialState: \input -> { input, shown: Loading }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Open }
  }

handle :: forall slots. Action -> H.HalogenM State Action slots Output AppM Unit
handle = case _ of
  Open -> do
    Dialog.open
    { queries } <- H.lift ask
    { input: { card, closesOn } } <- H.get
    void $ H.subscribe ado
      categories <- Query.watch queries.categories unit
      found <- Query.watch queries.statementEntries { card, closesOn }
      in Receive ({ categories: _, found: _ } <$> categories <*> found)
  Receive shown -> H.modify_ _ { shown = shown }
  Retry -> H.lift Env.retry
  Leave -> Dialog.close *> H.raise Closed

render :: forall widget. State -> HH.HTML widget Action
render { input: { dueOn }, shown } = Dialog.view
  { title, size: Dialog.Wide, leave: Leave }
  [ Page.loaded Retry shown \{ categories, found } ->
      [ FoundEntries.view { label: title, categories, openMonth: Nothing } found ]
  , HH.div [ css "buttons" ] [ Button.view (Button.secondary Forms.close Leave) ]
  ]
  where
  title = Words.entriesOf (Calendar.formatDay dueOn)
