-- | The closed months and the imported files, one beside the other.
module FinTrack.Page.History
  ( component
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Array as Array
import Data.Maybe (Maybe(..))
import FinTrack.Env (AppM, Env)
import FinTrack.Env as Env
import FinTrack.Page.History.Tables as Tables
import FinTrack.Server.Categories (Category)
import FinTrack.Server.History (Archive, History, MonthHistory, Origin(..))
import FinTrack.Server.History as History
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Confirm (Question)
import FinTrack.Ui.Confirm as Confirm
import FinTrack.Ui.Download as Download
import FinTrack.Ui.Figures as Figures
import FinTrack.Ui.FileKinds as FileKinds
import FinTrack.Ui.Html (maybeHtml, whenHtml)
import FinTrack.Ui.LineChart as LineChart
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Upload as Upload
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents as Cents
import FinTrack.Words.Files as Files
import FinTrack.Words.History as Words
import FinTrack.Words.Home as Home
import Halogen as H
import Halogen.Subscription (Emitter)

type Shown = { categories :: Array Category, history :: History }

type State = { shown :: Remote Shown, window :: Maybe Window }

data Window
  = Importing
  | Asking Question

data Action
  = Follow
  | Receive (Remote Shown)
  | Retry
  | Open Window
  | Shut

type Slots =
  ( download :: Download.Slot
  , lineChart :: LineChart.Slot
  , question :: Confirm.Slot Unit
  , upload :: Upload.Slot Unit
  )

type Html = H.ComponentHTML Action Slots AppM

component :: forall query. H.Component query Unit Void AppM
component = H.mkComponent
  { initialState: \_ -> { shown: Loading, window: Nothing }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Follow }
  }

live :: Env -> Emitter (Remote Shown)
live { queries } = ado
  categories <- Query.watch queries.categories unit
  history <- Query.watch queries.history unit
  in { categories: _, history: _ } <$> categories <*> history

handle :: Action -> H.HalogenM State Action Slots Void AppM Unit
handle = case _ of
  Follow -> do
    env <- H.lift ask
    void (H.subscribe (Receive <$> live env))
  Receive shown -> H.modify_ _ { shown = shown }
  Retry -> H.lift Env.retry
  Open window -> H.modify_ _ { window = Just window }
  Shut -> H.modify_ _ { window = Nothing }

render :: State -> Html
render { shown, window } = Page.together
  [ Page.title Words.title
      [ Button.view (Button.secondary Files.importSheet (Open Importing))
      , Download.button
          { label: Files.exportSheet, path: History.filePath, name: Words.fileName }
      , Download.button { label: Files.report, path: History.reportPath, name: Words.reportName }
      ]
  , Page.loaded Retry shown \{ categories, history } ->
      if Array.null history.archives then [ Page.empty Words.empty ]
      else comparison categories history
  , maybeHtml window viewWindow
  ]

viewWindow :: Window -> Html
viewWindow = case _ of
  Importing -> Upload.window importing (const Shut)
  Asking question -> Confirm.ask question (const Shut)

importing :: Upload.Upload Unit
importing =
  { title: Words.importTitle
  , note: Words.importNote
  , files:
      { accept: FileKinds.statement
      , isMultiple: true
      , confirm: Files.send
      , send: Env.send <<< History.import_
      }
  }

comparison :: Array Category -> History -> Array Html
comparison categories history@{ summary, count, months, years, spending, archives } =
  [ Figures.figures Words.totals
      [ { label: Home.balance, value: Cents.format summary.balance }
      , { label: Home.income, value: Cents.format summary.income }
      , { label: Home.expense, value: Cents.format summary.expense }
      , { label: Words.entries, value: show count }
      ]
  , Page.panel { title: Words.accumulated, actions: [] } [ accumulatedChart months ]
  , Page.panel { title: Words.months, actions: [] } [ Tables.months months ]
  , whenHtml (Array.length years > 1) \_ ->
      Page.panel { title: Words.years, actions: [] } [ Tables.years years ]
  , whenHtml (not (Array.null spending)) \_ ->
      Page.panel { title: Words.spending, actions: [] }
        [ Figures.bars (Figures.spendingBars categories spending) ]
  , whenHtml (not (Array.null spending)) \_ ->
      Page.panel { title: Words.spendingByMonth, actions: [] }
        [ Tables.spendingByMonth categories history ]
  , Page.panel
      { title: Words.archives
      , actions: [ Button.view (Button.danger Words.clear (Open (Asking clearing))) ]
      }
      [ Tables.archives archiveActions archives ]
  ]

accumulatedChart :: Array MonthHistory -> Html
accumulatedChart months = LineChart.draw
  { label: Words.accumulated, moment: Words.month, points: map point months, before: Nothing }
  where
  point { month, accumulated } =
    { position: Calendar.position (Calendar.firstDay month)
    , amount: accumulated
    , label: Calendar.formatShortMonth month
    }

clearing :: Question
clearing =
  { title: Words.clear
  , text: Words.clearQuestion
  , confirm: Words.clearConfirm
  , change: Env.send History.clear
  }

-- | A closed month leaves the history when it is opened again, and not from here.
archiveActions :: Archive -> Array Html
archiveActions { id, name, origin } = case origin of
  ClosedMonth -> []
  ImportedFile -> [ Button.view (Button.quietAbout name Words.remove (Open (Asking question))) ]
  where
  question =
    { title: Words.deleteTitle
    , text: Words.deleteQuestion name
    , confirm: Words.remove
    , change: Env.send (History.remove id)
    }
