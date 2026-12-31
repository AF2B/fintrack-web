-- | What a person is saving for, and how much each category may take from a month.
module FinTrack.Page.Goals
  ( component
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import FinTrack.Env (AppM, Env, Selection)
import FinTrack.Env as Env
import FinTrack.Page.Goals.BudgetTable as BudgetTable
import FinTrack.Page.Goals.Contributions as Contributions
import FinTrack.Page.Goals.Forms as GoalForms
import FinTrack.Page.Goals.GoalList as GoalList
import FinTrack.Part.Months as Months
import FinTrack.Server.Budgets (Budget, Budgets, Usual)
import FinTrack.Server.Budgets as Budgets
import FinTrack.Server.Failure (Failure(..))
import FinTrack.Server.Goals (Goal, Goals)
import FinTrack.Server.Goals as Goals
import FinTrack.Server.Live as Live
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote)
import FinTrack.Server.Remote as Remote
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Confirm (Question)
import FinTrack.Ui.Confirm as Confirm
import FinTrack.Ui.Download as Download
import FinTrack.Ui.FileKinds as FileKinds
import FinTrack.Ui.Form as Form
import FinTrack.Ui.Html (maybeHtml)
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Progress (Progress(..))
import FinTrack.Ui.Progress as Progress
import FinTrack.Ui.Upload as Upload
import FinTrack.Value.Calendar (Month)
import FinTrack.Words.Budgets as BudgetWords
import FinTrack.Words.Files as Files
import FinTrack.Words.Forms as Forms
import FinTrack.Words.Goals as Words
import Halogen as H
import Halogen.Subscription (Emitter)

type Shown =
  { goals :: Remote Goals
  , selection :: Remote Selection
  , budgets :: Remote Budgets
  , usual :: Remote Usual
  }

type State =
  { shown :: Maybe Shown
  , window :: Maybe Window
  , progress :: Progress -- ^ of copying the budgets of the month before
  }

data Window
  = Changing (Maybe Goal) -- ^ nothing for a new one
  | Contributing Goal
  | Listing Goal
  | Limiting Month Budget
  | Importing
  | Asking Question

data Action
  = Follow
  | Receive Shown
  | Retry
  | ChooseMonth String
  | Copy Month
  | Open Window
  | Shut

type Slots =
  ( contributions :: Contributions.Slot
  , download :: Download.Slot
  , form :: Form.Slot Void String
  , question :: Confirm.Slot Unit
  , upload :: Upload.Slot Unit
  )

type Html = H.ComponentHTML Action Slots AppM

component :: forall query. H.Component query Unit Void AppM
component = H.mkComponent
  { initialState: \_ -> { shown: Nothing, window: Nothing, progress: Idle }
  , render: \state -> maybeHtml state.shown (render state)
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Follow }
  }

live :: Env -> Emitter Shown
live env@{ queries } = ado
  goals <- Query.watch queries.goals unit
  selection <- Env.selection env
  budgets <- ofMonth queries.budgets
  usual <- ofMonth queries.usual
  in { goals, selection, budgets, usual }
  where
  ofMonth :: forall value. Query.Query Month value -> Emitter (Remote value)
  ofMonth query = Live.whenLoaded (Env.selection env) \{ month } -> Query.watch query month

handle :: Action -> H.HalogenM State Action Slots Void AppM Unit
handle = case _ of
  Follow -> do
    env <- H.lift ask
    void (H.subscribe (Receive <$> live env))
  Receive shown -> H.modify_ _ { shown = Just shown }
  Retry -> H.lift Env.retry
  ChooseMonth code -> do
    H.modify_ _ { progress = Idle } -- what failed was about the other month
    Months.chosen code
  Copy month -> Progress.track (Env.send (Budgets.copy month)) \_ -> pure unit
  Open window -> H.modify_ _ { window = Just window }
  Shut -> H.modify_ _ { window = Nothing }

render :: State -> Shown -> Html
render { window, progress } shown = Page.together
  [ Page.title Words.title
      [ Button.view (Button.secondary Files.importSheet (Open Importing))
      , Download.button
          { label: Files.exportSheet, path: Goals.filePath, name: Words.fileName }
      ]
  , goalsPanel shown.goals
  , Page.loaded Retry shown.selection \selection ->
      [ budgetsPanel progress selection shown.budgets ]
  , maybeHtml window (viewWindow (Remote.loaded shown.usual))
  ]

viewWindow :: Maybe Usual -> Window -> Html
viewWindow usual = case _ of
  Changing existing -> Form.open "goal" (GoalForms.goal existing) (const Shut)
  Contributing goal -> Form.open "contribution" (GoalForms.contribution goal) (const Shut)
  Listing goal -> Contributions.open goal (const Shut)
  Limiting month budget -> Form.open "budget" (GoalForms.budget usual month budget) (const Shut)
  Importing -> Upload.window importing (const Shut)
  Asking question -> Confirm.ask question (const Shut)

importing :: Upload.Upload Unit
importing =
  { title: Words.importTitle
  , note: Words.importNote
  , files: { accept: FileKinds.sheet, isMultiple: false, confirm: Files.send, send: importFirst }
  }
  where
  importFirst files =
    maybe (pure (Left ChangedFile)) (Env.send <<< Goals.import_) (Array.head files)

goalsPanel :: Remote Goals -> Html
goalsPanel goals = Page.panel
  { title: Words.goals
  , actions: [ Button.view (Button.secondary Words.add (Open (Changing Nothing))) ]
  }
  [ Page.loaded Retry goals \known ->
      [ GoalList.view
          { edit: Open <<< Changing <<< Just
          , contribute: Open <<< Contributing
          , viewContributions: Open <<< Listing
          , delete: Open <<< Asking <<< deletion
          }
          known
      ]
  ]

deletion :: Goal -> Question
deletion { id, name } =
  { title: Words.deleteTitle
  , text: Words.deleteQuestion name
  , confirm: Forms.delete
  , change: Env.send (Goals.remove id)
  }

budgetsPanel :: Progress -> Selection -> Remote Budgets -> Html
budgetsPanel progress selection budgets = Page.panel
  { title: BudgetWords.title
  , actions:
      [ Months.picker ChooseMonth selection
      , Button.view
          ( (Button.secondary BudgetWords.copy (Copy selection.month))
              { isDisabled = Progress.isRunning progress }
          )
      ]
  }
  [ maybeHtml (Progress.failureOf progress) Page.failure
  , Page.loaded Retry budgets (BudgetTable.view (Open <<< Limiting selection.month))
  ]
