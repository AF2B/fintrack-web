-- | The goals, each one with how far it is and what it still needs.
module FinTrack.Page.Goals.GoalList
  ( Actions
  , view
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (maybe)
import FinTrack.Server.Goals (Goal, Goals, GoalsSummary, Status(..))
import FinTrack.Server.Goals as Goals
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Figures as Figures
import FinTrack.Ui.Html (css, whenHtml)
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Page as Page
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id as Id
import FinTrack.Value.Share as Share
import FinTrack.Words.Forms as Forms
import FinTrack.Words.Goals as Words
import Halogen.HTML as HH
import Halogen.HTML.Elements.Keyed as HK
import Halogen.HTML.Properties as HP
import Halogen.HTML.Properties.ARIA as ARIA
import Data.Tuple (Tuple(..))

-- | What a person can do with a goal.
type Actions action =
  { edit :: Goal -> action
  , contribute :: Goal -> action
  , viewContributions :: Goal -> action
  , delete :: Goal -> action
  }

view :: forall widget action. Actions action -> Goals -> HH.HTML widget action
view on { goals, summary }
  | Array.null goals = Page.empty Words.empty
  | otherwise =
      HH.div [ css "stack" ]
        [ totals summary
        , HK.ul [ css "goal-list" ] (map item goals)
        ]
      where
      item goal = Tuple (Id.toText goal.id) (HH.li_ [ card on goal ])

totals :: forall widget action. GoalsSummary -> HH.HTML widget action
totals summary = Figures.figures Words.totals
  [ { label: Words.saved, value: Cents.format summary.saved }
  , { label: Words.target, value: Cents.format summary.target }
  , { label: Words.remaining, value: Cents.format summary.remaining }
  , { label: Words.monthly, value: Cents.format summary.monthly }
  , { label: Words.completed, value: Words.completedOf summary.completed summary.count }
  , { label: Words.atRisk, value: show summary.atRisk }
  ]

card :: forall widget action. Actions action -> Goal -> HH.HTML widget action
card on goal@{ name, kind, status, saved, target, progress } =
  HH.article [ css "goal", ARIA.label name ]
    [ HH.div [ css "goal-header" ]
        [ HH.h3_ [ HH.text name ]
        , HH.span
            [ css "goal-status", HP.attr (HH.AttrName "data-status") (Goals.statusCode status) ]
            [ HH.text (Names.goalStatus status) ]
        ]
    , HH.p [ css "goal-kind" ] [ HH.text (Names.goalKind kind) ]
    , Figures.bars
        [ { key: unit
          , label: Words.savedOf (Cents.format saved) (Cents.format target)
          , value: Share.format progress
          , share: progress
          , isOver: false
          }
        ]
    , whenHtml (not isCompleted) \_ -> plan goal
    , HH.div [ css "goal-actions" ]
        [ whenHtml (not isCompleted) \_ -> Button.view
            ( (Button.secondary Words.contribute (on.contribute goal))
                { accessible = Words.contribute <> " " <> name }
            )
        , Button.view
            ( (Button.quiet Words.contributions (on.viewContributions goal))
                { accessible = Words.contributionsOf name }
            )
        , Button.view (Button.quietAbout name Forms.edit (on.edit goal))
        , Button.view (Button.quietAbout name Forms.delete (on.delete goal))
        ]
    ]
  where
  isCompleted = status == Completed

-- | What the goal still needs, and when it will be done.
plan :: forall widget action. Goal -> HH.HTML widget action
plan { remaining, monthly, deadline, requiredMonthly, projectedMonth } =
  HH.dl [ css "goal-plan" ]
    ( [ line Words.remaining (Cents.format remaining)
      , line Words.monthly (Cents.format monthly)
      , line Words.deadline (maybe Words.noDeadline Calendar.formatMonth deadline)
      ]
        <> maybe [] (const [ line Words.required (Cents.format requiredMonthly) ]) deadline
        <> [ line Words.projected (maybe Words.noProjection Calendar.formatMonth projectedMonth) ]
    )
  where
  line label value = HH.div_ [ HH.dt_ [ HH.text label ], HH.dd_ [ HH.text value ] ]
