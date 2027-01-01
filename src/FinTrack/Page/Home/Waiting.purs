-- | The entries that wait for the network, and what the person can do about each one.
module FinTrack.Page.Home.Waiting
  ( Actions
  , panel
  ) where

import Prelude

import Data.Array as Array
import Data.Map as Map
import Data.Maybe (Maybe(..))
import FinTrack.Outbox (Outbox, Waiting)
import FinTrack.Server.Failure (Failure)
import FinTrack.Server.Failure as Failure
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Html (css, whenHtml)
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Table as Table
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Id as Id
import FinTrack.Words.Failures as Failures
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Forms as Forms
import FinTrack.Words.Offline as Words
import Halogen.HTML as HH

type Actions action =
  { send :: action
  , edit :: Waiting -> action
  , discard :: Waiting -> action
  }

-- | Shows nothing when nothing waits.
panel :: forall widget action. Actions action -> Outbox -> HH.HTML widget action
panel on { waiting, refused, isSending } = whenHtml (not (Array.null waiting)) \_ ->
  HH.div [ css "waiting" ]
    [ Page.panel
        { title: Words.title
        , actions: [ idle (Button.secondary Words.sendNow on.send) ]
        }
        [ HH.p [ css "explanation" ] [ HH.text Words.explanation ]
        , Table.stacked (Id.toText <<< _.key) columns waiting
        ]
    ]
  where
  columns =
    [ Table.heading (Fields.label Description) \{ entry } -> [ HH.text entry.description ]
    , Table.date (Fields.label Date) \{ entry } -> [ HH.text (Calendar.formatDay entry.date) ]
    , Table.number (Fields.label Amount) \{ entry } -> [ HH.text (Names.amount entry) ]
    , Table.words Words.situation \{ key } -> [ HH.text (situationOf (Map.lookup key refused)) ]
    , Table.actions \one ->
        [ idle (Button.quietAbout (Names.entry one.entry) Forms.edit (on.edit one))
        , idle (Button.quietAbout (Names.entry one.entry) Words.discard (on.discard one))
        ]
    ]
  -- What is on its way cannot change.
  idle button = Button.view button { isDisabled = isSending }

situationOf :: Maybe Failure -> String
situationOf = case _ of
  Nothing -> Words.willSend
  Just failure
    | Array.null (Failure.fields failure) -> Failures.explain failure
    | otherwise -> Words.refusedFields
