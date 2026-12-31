-- | The frame of what a page shows: its title, its panels, and values on their way.
module FinTrack.Ui.Page
  ( empty
  , failure
  , failureWithRetry
  , loaded
  , panel
  , panelWith
  , picker
  , title
  , together
  ) where

import Prelude

import DOM.HTML.Indexed (HTMLsection)
import Data.Array (null)
import Data.Maybe (Maybe(..))
import FinTrack.Server.Failure (Failure(..), FileLine)
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Html (css, maybeHtml, whenHtml)
import FinTrack.Words.Failures as Failures
import FinTrack.Words.Remote as Words
import Halogen.HTML as HH
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Halogen.HTML.Properties.ARIA as ARIA

-- | The name of the page, and what a person does with all of it.
title :: forall widget action. String -> Array (HH.HTML widget action) -> HH.HTML widget action
title name actions = HH.div [ css "page-title" ]
  [ HH.h1 [ css "page-title-name" ] [ HH.text name ]
  , whenHtml (not (null actions)) \_ -> HH.div [ css "page-title-actions" ] actions
  ]

-- | A titled part of a page. It takes the focus when the line that a person was on is
-- | removed.
panel
  :: forall widget action
   . { title :: String, actions :: Array (HH.HTML widget action) }
  -> Array (HH.HTML widget action)
  -> HH.HTML widget action
panel = panelWith []

-- | A panel with more properties, such as an identifier that something else points to.
panelWith
  :: forall widget action
   . Array (HP.IProp HTMLsection action)
  -> { title :: String, actions :: Array (HH.HTML widget action) }
  -> Array (HH.HTML widget action)
  -> HH.HTML widget action
panelWith properties { title: name, actions } content = HH.section
  ([ css "panel", ARIA.label name, HP.tabIndex (-1) ] <> properties)
  ( [ HH.div [ css "panel-header" ]
        [ HH.h2 [ css "panel-title" ] [ HH.text name ]
        , whenHtml (not (null actions)) \_ -> HH.div [ css "panel-actions" ] actions
        ]
    ] <> content
  )

-- | What a list shows when it has nothing.
empty :: forall widget action. String -> HH.HTML widget action
empty text = HH.p [ css "table-empty" ] [ HH.text text ]

-- | Shows a value of the services in every situation of the request.
loaded
  :: forall value widget action
   . action -- ^ tries again
  -> Remote value
  -> (value -> Array (HH.HTML widget action))
  -> HH.HTML widget action
loaded retry remote draw = case remote of
  Loading -> HH.output_ [ HH.text Words.loading ]
  Failed cause -> failureWithRetry retry cause
  Loaded value _ -> together (draw value)

-- | Several parts of a page where only one is accepted. It has no box of its own.
together :: forall widget action. Array (HH.HTML widget action) -> HH.HTML widget action
together = HH.div [ css "joined" ]

-- | Says what went wrong.
failure :: forall widget action. Failure -> HH.HTML widget action
failure = note []

failureWithRetry :: forall widget action. action -> Failure -> HH.HTML widget action
failureWithRetry retry = note [ Button.view (Button.secondary Words.retry retry) ]

note :: forall widget action. Array (HH.HTML widget action) -> Failure -> HH.HTML widget action
note actions cause = HH.div [ css "failure-note", ARIA.role "alert" ]
  ( [ HH.p_ [ HH.text (Failures.explain cause) ] ]
      <> refusedLines (linesOf cause)
      <>
        [ maybeHtml (requestIdOf cause) \id ->
            HH.p [ css "failure-note-request" ] [ HH.text (Words.requestId <> " " <> id) ]
        ]
      <> actions
  )

refusedLines :: forall widget action. Array FileLine -> Array (HH.HTML widget action)
refusedLines lines
  | null lines = []
  | otherwise =
      [ HH.p_ [ HH.text Words.refusedLines ]
      , HH.ul [ css "failure-note-lines" ] (map refusedLine lines)
      ]
      where
      refusedLine { source, line, column } =
        HH.li_ [ HH.text (Words.refusedLine source line column) ]

linesOf :: Failure -> Array FileLine
linesOf = case _ of
  Refused refusal -> refusal.lines
  Unreachable -> []
  Unreadable -> []
  ChangedFile -> []

requestIdOf :: Failure -> Maybe String
requestIdOf = case _ of
  Refused refusal -> refusal.requestId
  Unreachable -> Nothing
  Unreadable -> Nothing
  ChangedFile -> Nothing

-- | A choice beside the title of a page.
picker
  :: forall widget action
   . { id :: String
     , label :: String
     , chosen :: String
     , options :: Array { value :: String, label :: String }
     , choose :: String -> action
     }
  -> HH.HTML widget action
picker { id, label, chosen, options, choose } = HH.div [ css "picker" ]
  [ HH.label [ HP.for id ] [ HH.text label ]
  , HH.select [ HP.id id, HE.onValueChange choose ] (map option options)
  ]
  where
  option { value, label: name } =
    HH.option [ HP.value value, HP.selected (value == chosen) ] [ HH.text name ]
