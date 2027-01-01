-- | Goes back in time: a month as it was on any day, and every action, to undo it.
module FinTrack.Page.Journal
  ( component
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Array as Array
import Data.Either (Either(..), either)
import Data.Foldable (for_)
import Data.Maybe (Maybe(..), fromMaybe, isJust, maybe)
import Effect.Class (liftEffect)
import FinTrack.Env (AppM, Env, Selection)
import FinTrack.Env as Env
import FinTrack.Page.Journal.Differences as Differences
import FinTrack.Page.Journal.Journey (Journey)
import FinTrack.Page.Journal.Journey as Journey
import FinTrack.Part.Months as MonthChoice
import FinTrack.Server.Accounts (Account)
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Entries (Summary, Transaction)
import FinTrack.Server.Journal (Action, Comparison, Difference, Instants, Journal)
import FinTrack.Server.Journal as Journal
import FinTrack.Server.Live as Live
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Server.Remote as Remote
import FinTrack.Server.Shared (Shared)
import FinTrack.Server.Shared as Shared
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Confirm (Question)
import FinTrack.Ui.Confirm as Confirm
import FinTrack.Ui.Html (classes, css, detail, maybeHtml, whenHtml)
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Table as Table
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id as Id
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Home as Home
import FinTrack.Words.Journal as Words
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Halogen.Subscription (Emitter)

type Shown =
  { today :: Day
  , selection :: Remote Selection
  , categories :: Remote (Array Category)
  , accounts :: Remote (Array Account)
  , journey :: Journey
  , journal :: Remote Journal
  , comparison :: Remote Comparison
  }

type State =
  { journey :: Maybe (Shared Journey)
  , shown :: Maybe Shown
  , question :: Maybe Question
  }

data Step
  = Follow
  | Receive Shown
  | Retry
  | ChooseMonth String
  | Travel (Journey -> Journey)
  | Open Question
  | Shut

type Slots = (question :: Confirm.Slot Unit)

type Html = H.ComponentHTML Step Slots AppM

component :: forall query. H.Component query Unit Void AppM
component = H.mkComponent
  { initialState: \_ -> { journey: Nothing, shown: Nothing, question: Nothing }
  , render: \{ shown, question } -> maybeHtml shown (render question)
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Follow }
  }

live :: Env -> Day -> Shared Journey -> Emitter Shown
live env@{ queries } today shared = ado
  selection <- Env.selection env
  categories <- Query.watch queries.categories unit
  accounts <- Query.watch queries.accounts unit
  journey <- Shared.watch shared
  journal <- Live.switch (Shared.watch shared) \{ older } -> Query.watch queries.journal older
  comparison <- Live.whenLoaded (Env.selection env) \{ month } ->
    Live.whenLoaded (Query.watch queries.journal Nothing) \{ knownSince } ->
      Live.switch (Journey.instantsOf { today, knownSince, month } <$> Shared.watch shared)
        (either (const (pure Loading)) (Query.watch queries.comparison))
  in { today, selection, categories, accounts, journey, journal, comparison }

handle :: Step -> H.HalogenM State Step Slots Void AppM Unit
handle = case _ of
  Follow -> do
    env <- H.lift ask
    today <- liftEffect Calendar.today
    journey <- liftEffect (Shared.new Journey.start)
    H.modify_ _ { journey = Just journey }
    void (H.subscribe (Receive <$> live env today journey))
  Receive shown -> H.modify_ _ { shown = Just shown }
  Retry -> H.lift Env.retry
  ChooseMonth code -> MonthChoice.chosen code
  Travel change -> do
    { journey } <- H.get
    for_ journey (liftEffect <<< Shared.modify change)
  Open question -> H.modify_ _ { question = Just question }
  Shut -> H.modify_ _ { question = Nothing }

render :: Maybe Question -> Shown -> Html
render question shown = Page.loaded Retry shown.selection \selection ->
  [ Page.title Words.title [ MonthChoice.picker ChooseMonth selection ]
  , Page.loaded Retry shown.journal \journal ->
      [ monthPanel shown selection journal
      , actionPanel shown journal
      ]
  , maybeHtml question \asked -> Confirm.ask asked (const Shut)
  ]

knownOf :: Shown -> Differences.Known
knownOf { categories, accounts } =
  { categories: fromMaybe [] (Remote.loaded categories), accounts: fromMaybe [] (Remote.loaded accounts) }

monthPanel :: Shown -> Selection -> Journal -> Html
monthPanel shown@{ today, journey, comparison } { month } { knownSince } =
  Page.panel { title: Words.agoTitle, actions: [] }
    [ HH.p [ css "explanation" ] [ HH.text Words.explanation ]
    , HH.div [ css "filter" ]
        [ dayField { label: Words.on, written: firstDay, from: knownSince, to: today }
            \written -> Travel _ { on = Just written }
        , dayField { label: Words.compareWith, written: journey.until, from: knownSince, to: today }
            \written -> Travel _ { until = written }
        ]
    , case chosen of
        Left problem -> HH.p [ css "change-problem" ] [ HH.text problem ]
        Right instants -> Page.loaded Retry comparison (comparisonParts (knownOf shown) instants)
    ]
  where
  chosen = Journey.instantsOf { today, knownSince, month } journey
  firstDay = fromMaybe (either (const "") (Calendar.dayText <<< _.on) chosen) journey.on

dayField
  :: forall widget action
   . { label :: String, written :: String, from :: Day, to :: Day }
  -> (String -> action)
  -> HH.HTML widget action
dayField { label, written, from, to } write = HH.label_
  [ HH.text label
  , HH.input
      [ HP.type_ HP.InputDate
      , HP.attr (HH.AttrName "min") (Calendar.dayText from)
      , HP.attr (HH.AttrName "max") (Calendar.dayText to)
      , HP.value written
      , HE.onValueInput write
      ]
  ]

comparisonParts :: forall widget action. Differences.Known -> Instants -> Comparison -> Array (HH.HTML widget action)
comparisonParts known { on, until } { before, after, differences } =
  [ summaryTable { first, second: maybe Words.now (Words.onDay <<< Calendar.formatDay) until } before.summary after
  , HH.h3 [ css "inflation-heaviest" ] [ HH.text Words.whatChanged ]
  , if Array.null differences then Page.empty Words.noChange
    else differenceList known differences
  , whenHtml (not (Array.null before.transactions)) \_ -> HH.details [ css "journal-entries" ]
      [ HH.summary_
          [ HH.text (Words.entriesThen before.count (Calendar.formatDay on)) ]
      , entryTable known before.transactions
      ]
  ]
  where
  first = Words.onDay (Calendar.formatDay on)

summaryTable
  :: forall widget action
   . { first :: String, second :: String }
  -> Summary
  -> Summary
  -> HH.HTML widget action
summaryTable { first, second } before after = Table.stacked _.name
  [ Table.heading Home.summary \{ name } -> [ HH.text name ]
  , Table.number first \line -> [ HH.text (Cents.format line.before) ]
  , Table.number second \line -> [ HH.text (Cents.format line.after) ]
  ]
  [ lineOf Home.balance _.balance, lineOf Home.income _.income, lineOf Home.expense _.expense ]
  where
  lineOf name read = { name, before: read before, after: read after }

differenceList :: forall widget action. Differences.Known -> Array Difference -> HH.HTML widget action
differenceList known differences = HH.ul [ classes [ "changes", "journal-differences" ] ]
  (map (\one -> HH.li_ [ HH.text (Differences.sentence known one) ]) differences)

entryTable :: forall widget action. Differences.Known -> Array Transaction -> HH.HTML widget action
entryTable { categories } = Table.scrolling (Id.toText <<< _.id)
  [ Table.date (Fields.label Date) \{ date } -> [ HH.text (Calendar.formatDay date) ]
  , Table.words (Fields.label Description) \{ description } -> [ HH.text description ]
  , Table.text (Fields.label Category) \{ category } -> [ HH.text (Names.category categories category) ]
  , Table.number (Fields.label Amount) \entry -> [ HH.text (Names.amount entry) ]
  ]

actionPanel :: Shown -> Journal -> Html
actionPanel shown@{ journey } { knownSince, actions, next } =
  Page.panel { title: Words.actions, actions: [] }
    [ HH.p [ css "explanation" ] [ HH.text (Words.since (Calendar.formatDay knownSince)) ]
    , if Array.null actions then Page.empty Words.noActions
      else actionTable (knownOf shown) actions
    , HH.div [ css "journal-pages" ]
        [ whenHtml (isJust journey.older) \_ ->
            Button.view (Button.secondary Words.newest (Travel _ { older = Nothing }))
        , maybeHtml next \place ->
            Button.view (Button.secondary Words.older (Travel _ { older = Just place }))
        ]
    ]

actionTable :: forall widget. Differences.Known -> Array Action -> HH.HTML widget Step
actionTable known = Table.stacked (Id.toText <<< _.id)
  [ Table.date Words.happened \{ at } -> [ HH.text (Calendar.formatMoment at) ]
  , Table.words Words.what \action ->
      [ HH.text (countOf action)
      , HH.ul [ css "journal-changes" ] (map line action.entries)
      , whenHtml (others action > 0) \_ -> detail [ HH.text (Words.more (others action)) ]
      ]
  , Table.actions \action ->
      if action.canUndo then
        [ Button.view (Button.quietAbout (countOf action) Words.undo (Open (undoing action))) ]
      else []
  ]
  where
  line one = HH.li_ [ HH.text (Differences.sentence known one) ]
  others { created, changed, removed, entries } = created + changed + removed - Array.length entries

countOf :: Action -> String
countOf { created, changed, removed } = Words.count { created, changed, removed }

undoing :: Action -> Question
undoing action =
  { title: Words.undoTitle
  , text: Words.undoQuestion (countOf action) (Calendar.formatMoment action.at)
      <> (if action.removed > 0 then " " <> Words.withoutReceipts else "")
  , confirm: Words.undo
  , change: Env.send (Journal.undo action.id)
  }
