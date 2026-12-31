-- | Tries out decisions before taking them, and shows what they do to the months ahead.
module FinTrack.Page.Simulation
  ( component
  ) where

import Prelude

import Control.Monad.Reader (ask, asks)
import Data.Array as Array
import Data.Foldable (for_)
import Data.Int as Int
import Data.Maybe (Maybe(..), fromMaybe, isJust)
import Effect.Class (liftEffect)
import FinTrack.Decisions (Decisions, Listed)
import FinTrack.Decisions as Decisions
import FinTrack.Env (AppM, Env)
import FinTrack.Env as Env
import FinTrack.Page.Simulation.Forms as DecisionForms
import FinTrack.Page.Simulation.Result as Result
import FinTrack.Server.Accounts (Account)
import FinTrack.Server.Failure as Failure
import FinTrack.Server.Goals (Goals)
import FinTrack.Server.Live as Live
import FinTrack.Server.Plans (Plans)
import FinTrack.Server.Query as Query
import FinTrack.Server.Recurring (Recurring)
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Server.Remote as Remote
import FinTrack.Server.Shared as Shared
import FinTrack.Server.Simulation (Change(..), Simulation)
import FinTrack.Server.Simulation as Simulation
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Form as Form
import FinTrack.Ui.Html (css, maybeHtml)
import FinTrack.Ui.LineChart as LineChart
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Notice as Notice
import FinTrack.Ui.Page as Page
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Words.Simulation as Words
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Elements.Keyed as HK
import Data.Tuple (Tuple(..))
import Halogen.Subscription (Emitter)

type Shown =
  { today :: Day
  , decisions :: Decisions
  , simulation :: Remote Simulation
  , accounts :: Remote (Array Account)
  , recurring :: Remote (Array Recurring)
  , plans :: Remote Plans
  , goals :: Remote Goals
  }

type State = { shown :: Maybe Shown, window :: Maybe Window }

data Window
  = Buy
  | AddEveryMonth
  | ChangeRecurring (Array Recurring)
  | Settle Plans
  | Live Cents

data Action
  = Follow
  | Receive Shown
  | Retry
  | Open Window
  | Shut
  | ChooseMonths String
  | Remove Int
  | Clear

type Slots =
  ( form :: Form.Slot Void String
  , lineChart :: LineChart.Slot
  , notice :: Notice.Slot
  )

type Html = H.ComponentHTML Action Slots AppM

component :: forall query. H.Component query Unit Void AppM
component = H.mkComponent
  { initialState: \_ -> { shown: Nothing, window: Nothing }
  , render: \{ shown, window } -> maybeHtml shown (render window)
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Follow }
  }

live :: Day -> Env -> Emitter Shown
live today env@{ queries } = ado
  decisions <- Shared.watch env.decisions
  simulation <- Live.keepingLast $ Live.switch (Shared.watch env.decisions) \decisions ->
    { subject: unit, remote: _ }
      <$> Query.watch queries.simulation (Decisions.scenario today decisions)
  accounts <- Query.watch queries.accounts unit
  recurring <- Query.watch queries.recurring unit
  plans <- Query.watch queries.plans unit
  goals <- Query.watch queries.goals unit
  in { today, decisions, simulation, accounts, recurring, plans, goals }

handle :: Action -> H.HalogenM State Action Slots Void AppM Unit
handle = case _ of
  Follow -> do
    env <- H.lift ask
    today <- liftEffect Calendar.today
    void (H.subscribe (Receive <$> live today env))
  Receive shown -> H.modify_ _ { shown = Just shown }
  Retry -> H.lift Env.retry
  Open window -> H.modify_ _ { window = Just window }
  Shut -> H.modify_ _ { window = Nothing }
  ChooseMonths code -> for_ (Int.fromString code) \months -> change _ { months = months }
  Remove number -> change (Decisions.remove number)
  Clear -> change _ { made = [] }

change :: (Decisions -> Decisions) -> H.HalogenM State Action Slots Void AppM Unit
change how = H.lift (asks _.decisions) >>= liftEffect <<< Shared.modify how

render :: Maybe Window -> Shown -> Html
render window shown = Page.together
  [ Page.title Words.title
      [ Page.picker
          { id: "picker-period"
          , label: Words.months
          , chosen: show shown.decisions.months
          , options: map period Decisions.monthsChoices
          , choose: ChooseMonths
          }
      ]
  , changesPanel shown
  , resultPanels shown
  , maybeHtml window (viewWindow shown)
  ]
  where
  period months = { value: show months, label: Words.monthCount months }

viewWindow :: Shown -> Window -> Html
viewWindow { today, accounts } = case _ of
  Buy -> Form.open "purchase"
    (DecisionForms.purchase (fromMaybe [] (Remote.loaded accounts)) today)
    (const Shut)
  AddEveryMonth -> Form.open "monthly" (DecisionForms.everyMonth current) (const Shut)
  ChangeRecurring [] -> notice Words.changeRecurring Words.noRecurring
  ChangeRecurring known ->
    Form.open "recurring" (DecisionForms.recurring current known) (const Shut)
  Settle { plans: [] } -> notice Words.settle Words.noPlans
  Settle { plans } -> Form.open "settlement" (DecisionForms.settlement plans) (const Shut)
  Live amount -> Form.open "living" (DecisionForms.living amount) (const Shut)
  where
  current = Calendar.monthOf today
  notice title text = Notice.open { title, text } (const Shut)

changesPanel :: Shown -> Html
changesPanel { today, decisions, simulation, recurring, plans } = Page.panel
  { title: Words.changes
  , actions: if Array.null listed then [] else [ Button.view (Button.quiet Words.clear Clear) ]
  }
  [ HH.p [ css "explanation" ] [ HH.text Words.explanation ]
  , HH.div [ css "change-kinds" ]
      [ kind Words.buy Simulation.purchase (Just Buy)
      , kind Words.everyMonth Simulation.everyMonth (Just AddEveryMonth)
      , kind Words.changeRecurring Simulation.recurringChange
          (ChangeRecurring <$> Remote.loaded recurring)
      , kind Words.settle Simulation.settlement (Settle <$> Remote.loaded plans)
      ]
  , if Array.null listed then HH.p_ [ HH.text Words.noChanges ]
    else HK.ul [ css "changes" ] (map changeLine listed)
  ]
  where
  listed = Decisions.list today (refusedFields simulation) decisions

  -- A kind that depends on what is still on its way waits for it.
  kind :: forall detail. String -> (Change -> Maybe detail) -> Maybe Window -> Html
  kind label ofKind window = Button.view case window of
    Just known -> (Button.secondary label (Open known)) { isDisabled = isFull ofKind }
    Nothing -> (Button.secondary label Shut) { isDisabled = true }

  isFull :: forall detail. (Change -> Maybe detail) -> Boolean
  isFull ofKind = Array.length (Array.filter (isJust <<< ofKind <<< _.change) listed) >= mostOfKind

mostOfKind :: Int
mostOfKind = 20

refusedFields :: Remote Simulation -> Array String
refusedFields = case _ of
  Loading -> []
  Failed failure -> Failure.fields failure
  Loaded _ _ -> []

changeLine :: Listed -> Tuple String Html
changeLine { number, label, change: made, problem } = Tuple (show number) $ HH.li_
  [ HH.strong_ [ HH.text label ]
  , HH.span [ css "change-effect" ] [ HH.text (describe made) ]
  , maybeHtml problem \known -> HH.span [ css "change-problem" ] [ HH.text (Words.problem known) ]
  , Button.view ((Button.quiet Words.remove (Remove number)) { accessible = Words.removeOf label })
  ]

-- | Says a decision in a few words.
describe :: Change -> String
describe = case _ of
  Buying { amount, installments, date } ->
    Words.purchase (Cents.format amount) installments (Calendar.formatDay date)
  EveryMonth monthly@{ from, until } ->
    Words.monthly (Names.amount monthly) (Calendar.formatMonth from) (Calendar.formatMonth <$> until)
  ChangingRecurring { amount, from }
    | amount == Cents.zero -> Words.recurringEnded (Calendar.formatMonth from)
    | otherwise -> Words.recurringChanged (Cents.format amount) (Calendar.formatMonth from)
  Settling { amount } -> Words.settlement (Cents.format amount)

resultPanels :: Shown -> Html
resultPanels { decisions, simulation, goals } = Page.loaded Retry simulation \result ->
  [ Page.panel { title: Words.result, actions: [] }
      [ Result.comparison isChanged result
      , maybeHtml (Remote.loaded goals) (Result.goalsNote result.changed.average)
      , HH.div [ css "result-note" ]
          [ HH.text (Words.living (Cents.format result.living) <> " ")
          , Button.view (Button.quiet Words.changeLiving (Open (Live result.living)))
          ]
      , LineChart.draw (Result.line isChanged result)
      ]
  , Result.cardsPanel result.cards
  ]
  where
  isChanged = not (Array.null decisions.made)
