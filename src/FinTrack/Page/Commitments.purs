-- | What a person already owes: purchases split over months, entries that repeat, and
-- | how the next months end because of them.
module FinTrack.Page.Commitments
  ( component
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Array (null)
import Data.Maybe (Maybe(..), maybe)
import Effect.Class (liftEffect)
import FinTrack.Env (AppM, Env, Selection)
import FinTrack.Env as Env
import FinTrack.Part.Months as Months
import FinTrack.Part.RecurringForm as RecurringForm
import FinTrack.Server.Accounts (Account)
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Entries (Summary)
import FinTrack.Server.Http (Request)
import FinTrack.Server.Months (ForecastMonth)
import FinTrack.Server.Plans (Plan, Plans)
import FinTrack.Server.Plans as Plans
import FinTrack.Server.Query as Query
import FinTrack.Server.Recurring (Recurring)
import FinTrack.Server.Recurring as Recurring
import FinTrack.Server.Remote (Remote)
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Confirm (Question)
import FinTrack.Ui.Confirm as Confirm
import FinTrack.Ui.Field as Field
import FinTrack.Ui.Figures as Figures
import FinTrack.Ui.Form (Form)
import FinTrack.Ui.Form as Form
import FinTrack.Ui.Html (css, detail, maybeHtml, whenHtml)
import FinTrack.Ui.Movement as Movement
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Progress (Progress(..))
import FinTrack.Ui.Progress as Progress
import FinTrack.Ui.Table as Table
import FinTrack.Ui.Typed as Typed
import FinTrack.Value.Calendar (Day, Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (RecurringId)
import FinTrack.Value.Id as Id
import FinTrack.Words.Commitments as Words
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Forecast as Forecast
import FinTrack.Words.Forms as Forms
import FinTrack.Words.Home as Home
import Halogen as H
import Halogen.HTML as HH
import Halogen.Subscription (Emitter)
import Record as Record

type Shown =
  { selection :: Remote Selection
  , categories :: Remote (Array Category)
  , accounts :: Remote (Array Account)
  , plans :: Remote Plans
  , recurring :: Remote (Array Recurring)
  , everyMonth :: Remote Summary
  , forecast :: Remote (Array ForecastMonth)
  }

type State =
  { shown :: Maybe Shown
  , window :: Maybe Window
  , progress :: Progress -- ^ of the entries being created in the month
  , applied :: Maybe Int -- ^ how many entries the month just received
  }

data Window
  = Purchase Day
  | Repetition RecurringForm.Origin
  | Asking Question

data Action
  = Follow
  | Receive Shown
  | Retry
  | ChooseMonth String
  | AddPurchase Month
  | Open Window
  | Shut
  | Apply Month (Maybe RecurringId)

type Slots = (form :: Form.Slot Void String, question :: Confirm.Slot Unit)

type Html = H.ComponentHTML Action Slots AppM

component :: forall query. H.Component query Unit Void AppM
component = H.mkComponent
  { initialState: \_ -> { shown: Nothing, window: Nothing, progress: Idle, applied: Nothing }
  , render: \state -> maybeHtml state.shown (render state)
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Follow }
  }

live :: Env -> Emitter Shown
live env@{ queries } = ado
  selection <- Env.selection env
  categories <- Query.watch queries.categories unit
  accounts <- Query.watch queries.accounts unit
  plans <- Query.watch queries.plans unit
  recurring <- Query.watch queries.recurring unit
  everyMonth <- Query.watch queries.recurringSummary unit
  forecast <- Query.watch queries.forecast unit
  in { selection, categories, accounts, plans, recurring, everyMonth, forecast }

handle :: Action -> H.HalogenM State Action Slots Void AppM Unit
handle = case _ of
  Follow -> do
    env <- H.lift ask
    void (H.subscribe (Receive <$> live env))
  Receive shown -> H.modify_ _ { shown = Just shown }
  Retry -> H.lift Env.retry
  ChooseMonth code -> do
    H.modify_ _ { applied = Nothing, progress = Idle } -- they were about the other month
    Months.chosen code
  AddPurchase month -> do
    today <- liftEffect Calendar.today
    H.modify_ _ { window = Just (Purchase (Movement.firstDayOf today month)) }
  Open window -> H.modify_ _ { window = Just window }
  Shut -> H.modify_ _ { window = Nothing }
  Apply month id -> do
    H.modify_ _ { applied = Nothing }
    Progress.track (Env.send (applyTo month id)) \created ->
      H.modify_ _ { applied = Just created }

applyTo :: Month -> Maybe RecurringId -> Request Int
applyTo month = maybe (Recurring.applyAll month) (Recurring.applyOne month)

render :: State -> Shown -> Html
render state shown = Page.loaded Retry basics \{ selection, categories } ->
  [ Page.title Words.title [ Months.picker ChooseMonth selection ]
  , plansPanel shown selection.month categories
  , recurringPanel state shown selection.month categories
  , forecastPanel shown.forecast
  , maybeHtml state.window (viewWindow categories)
  ]
  where
  basics = { selection: _, categories: _ } <$> shown.selection <*> shown.categories

viewWindow :: Array Category -> Window -> Html
viewWindow categories = case _ of
  Purchase firstDay -> Form.open "purchase" (purchaseForm categories firstDay) (const Shut)
  Repetition origin -> Form.open "repetition" (RecurringForm.form categories origin) (const Shut)
  Asking question -> Confirm.ask question (const Shut)

plansPanel :: Shown -> Month -> Array Category -> Html
plansPanel { plans, accounts } month categories = Page.panel
  { title: Words.plans
  , actions: [ Button.view (Button.secondary Words.addPlan (AddPurchase month)) ]
  }
  [ Page.loaded Retry plans \known ->
      if null known.plans then [ Page.empty Words.noPlans ]
      else
        [ HH.div [ css "stack" ]
            [ Figures.figures Words.totals
                [ { label: Words.committed, value: Cents.format known.committed }
                , { label: Words.committedSoon known.soonMonths
                  , value: Cents.format known.committedSoon
                  }
                ]
            , planTable accounts categories known.plans
            ]
        ]
  ]

planTable :: Remote (Array Account) -> Array Category -> Array Plan -> Html
planTable accounts categories = Table.stacked (Id.toText <<< _.id)
  [ Table.words (Fields.label Description) \plan -> [ HH.text plan.description ]
  , Table.text (Fields.label Category) \plan ->
      [ HH.text (Names.category categories plan.category)
      , Names.accountDetail accounts plan.account
      ]
  , Table.muted (Fields.label Installments) \plan ->
      [ HH.text (Words.paid plan.paidCount plan.count) ]
  , Table.text Words.next \plan ->
      [ HH.text (Cents.format plan.nextAmount)
      , detail [ HH.text (Calendar.formatMonth plan.nextMonth) ]
      ]
  , Table.number Words.remaining \plan ->
      [ HH.text (Cents.format plan.remaining), detail [ HH.text (Cents.format plan.total) ] ]
  , Table.actions planActions
  ]

planActions :: Plan -> Array Html
planActions plan@{ id, description } =
  [ about Words.anticipate
      { title: Words.anticipateTitle
      , text: Words.anticipateQuestion description
      , confirm: Words.anticipate
      , change: Env.send (Plans.anticipate plan)
      }
  , about Words.settle
      { title: Words.settleTitle
      , text: Words.settleQuestion description
      , confirm: Words.settle
      , change: Env.send (Plans.settle id)
      }
  , about Forms.delete
      { title: Words.deletePlanTitle
      , text: Words.deletePlanQuestion description
      , confirm: Forms.delete
      , change: Env.send (Plans.remove id)
      }
  ]
  where
  about label = Button.view <<< Button.quietAbout description label <<< Open <<< Asking

-- | A purchase split over months, with the day of its first installment.
purchaseForm :: Array Category -> Day -> Form Void
purchaseForm categories firstDay = Form.new Words.addPlan fields \key typed -> ado
  movement <- Movement.read typed
  date <- Typed.day Date typed
  installments <- Typed.number Installments typed
  in Env.send (Plans.create key installments (Record.merge movement { date }))
  where
  fields :: Form.Fields
  fields refused =
    [ Movement.draw
        { initial: Nothing
        , categories
        , amountLabel: Words.totalAmount
        , moment:
            [ Field.number (Field.named Installments refused)
                { initial: Just fewestInstallments, min: fewestInstallments, max: mostInstallments }
            , Field.day ((Field.named Date refused) { label = Words.firstDate }) firstDay
            ]
        , refused
        }
    ]

fewestInstallments :: Int
fewestInstallments = 2

mostInstallments :: Int
mostInstallments = 120

recurringPanel :: State -> Shown -> Month -> Array Category -> Html
recurringPanel { progress, applied } shown month categories = Page.panel
  { title: Words.recurring
  , actions:
      [ HH.output_ [ maybeHtml applied (HH.text <<< Words.applied) ]
      , Button.view ((Button.secondary Words.applyAll (Apply month Nothing)) { isDisabled = isApplying })
      , Button.view (Button.secondary Words.addRecurring (Open (Repetition RecurringForm.Blank)))
      ]
  }
  [ maybeHtml (Progress.failureOf progress) Page.failure
  , Page.loaded Retry shown.recurring \known ->
      if null known then [ Page.empty Words.noRecurring ]
      else
        [ Page.loaded Retry shown.everyMonth \summary -> [ everyMonthFigures summary ]
        , recurringTable
            { accounts: shown.accounts, categories, month, isApplying }
            known
        ]
  ]
  where
  isApplying = Progress.isRunning progress

everyMonthFigures :: Summary -> Html
everyMonthFigures { balance, income, expense } = Figures.figures Words.everyMonth
  [ { label: Words.isLeft, value: Cents.format balance }
  , { label: Words.comesIn, value: Cents.format income }
  , { label: Words.goesOut, value: Cents.format expense }
  ]

recurringTable
  :: { accounts :: Remote (Array Account)
     , categories :: Array Category
     , month :: Month
     , isApplying :: Boolean
     }
  -> Array Recurring
  -> Html
recurringTable { accounts, categories, month, isApplying } = Table.stacked (Id.toText <<< _.id)
  [ Table.words (Fields.label Description) \{ description, note } ->
      [ HH.text description, whenHtml (note /= "") \_ -> detail [ HH.text note ] ]
  , Table.text (Fields.label Category) \{ category, account } ->
      [ HH.text (Names.category categories category), Names.accountDetail accounts account ]
  , Table.muted (Fields.label DayOfMonth) \{ day } -> [ HH.text (Words.day day) ]
  , Table.muted Words.lastMonth \{ lastMonth } ->
      [ HH.text (maybe Words.never Calendar.formatMonth lastMonth) ]
  , Table.number (Fields.label Amount) \recurring -> [ HH.text (Names.amount recurring) ]
  , Table.actions recurringActions
  ]
  where
  recurringActions recurring@{ id, description } =
    [ Button.view
        ( (Button.quietAbout description Words.apply (Apply month (Just id)))
            { isDisabled = isApplying }
        )
    , Button.view $ Button.quietAbout description Forms.edit
        $ Open (Repetition (RecurringForm.Existing recurring))
    , Button.view $ Button.quietAbout description Forms.delete $ Open $ Asking
        { title: Words.deleteRecurringTitle
        , text: Words.deleteRecurringQuestion description
        , confirm: Forms.delete
        , change: Env.send (Recurring.remove id)
        }
    ]

forecastPanel :: Remote (Array ForecastMonth) -> Html
forecastPanel forecast = Page.panel { title: Forecast.title, actions: [] }
  [ HH.p [ css "explanation" ] [ HH.text Forecast.explanation ]
  , Page.loaded Retry forecast \months -> [ forecastTable months ]
  ]

forecastTable :: Array ForecastMonth -> Html
forecastTable = Table.stacked (Calendar.monthText <<< _.month)
  [ Table.heading Forecast.month \{ month } -> [ HH.text (Calendar.formatMonth month) ]
  -- First, so that a phone shows it without scrolling.
  , Table.number Forecast.final \{ accumulated } -> [ HH.text (Cents.format accumulated) ]
  , Table.number Home.income \{ summary } -> [ HH.text (Cents.format summary.income) ]
  , Table.number Home.expense \{ summary } -> [ HH.text (Cents.format summary.expense) ]
  ]

