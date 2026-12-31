-- | Says what was just deleted, and takes it back.
module FinTrack.Page.Home.Undo
  ( Output(..)
  , Slot
  , note
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import FinTrack.Env (AppM)
import FinTrack.Env as Env
import FinTrack.Server.Entries (Transaction)
import FinTrack.Server.Entries as Entries
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Html (css, maybeHtml)
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Progress (Progress(..))
import FinTrack.Ui.Progress as Progress
import FinTrack.Value.Calendar as Calendar
import FinTrack.Words.Entries as Words
import Halogen as H
import Halogen.HTML as HH
import Type.Proxy (Proxy(..))

data Output = Restored

type Slot = forall query. H.Slot query Output Unit

type State = { deleted :: Array Transaction, progress :: Progress }

data Action
  = Receive (Array Transaction)
  | Undo

note
  :: forall action slots
   . Array Transaction
  -> (Output -> action)
  -> H.ComponentHTML action (undo :: Slot | slots) AppM
note = HH.slot (Proxy @"undo") unit component

component :: forall query. H.Component query (Array Transaction) Output AppM
component = H.mkComponent
  { initialState: \deleted -> { deleted, progress: Idle }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, receive = Just <<< Receive }
  }

handle :: forall slots. Action -> H.HalogenM State Action slots Output AppM Unit
handle = case _ of
  Receive deleted -> do
    before <- H.gets _.deleted
    when (map _.id before /= map _.id deleted) (H.put { deleted, progress: Idle })
  Undo -> do
    { deleted } <- H.get
    Progress.track (Env.send (Entries.restore (map _.id deleted))) \_ -> do
      for_ (Array.head deleted) \{ date } -> H.lift (Env.chooseMonth (Calendar.monthOf date))
      H.raise Restored

render :: forall widget. State -> HH.HTML widget Action
render { deleted, progress } = HH.div [ css "undo" ]
  [ HH.div [ css "undo-row" ]
      [ HH.output_ [ HH.text what ]
      , Button.view
          ((Button.secondary Words.undo Undo) { isDisabled = Progress.isRunning progress })
      ]
  , maybeHtml (Progress.failureOf progress) Page.failure
  ]
  where
  what = case deleted of
    [ { description } ] -> Words.deleted description
    many -> Words.deletedMany (Array.length many)
