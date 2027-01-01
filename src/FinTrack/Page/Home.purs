-- | The sheet of a month: its numbers, its entries, and everything that changes them.
module FinTrack.Page.Home
  ( component
  ) where

import Prelude

import Control.Monad.Reader (ask, asks)
import Data.Array as Array
import Data.Either (Either(..))
import Data.Foldable (elem)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.Set (Set)
import Data.Set as Set
import Effect.Class (liftEffect)
import FinTrack.Delivery as Delivery
import FinTrack.Env (AppM, Env, Selection)
import FinTrack.Env as Env
import FinTrack.Navigation as Navigation
import FinTrack.Outbox (Outbox, Waiting)
import FinTrack.Outbox as Outbox
import FinTrack.Page.Home.Allowance as AllowancePanel
import FinTrack.Page.Home.Entries (Dates)
import FinTrack.Page.Home.Entries as EntryList
import FinTrack.Page.Home.EntryForm as EntryForm
import FinTrack.Page.Home.Order (Order(..))
import FinTrack.Page.Home.Order as Order
import FinTrack.Page.Home.Overview as Overview
import FinTrack.Page.Home.Receipt as Receipt
import FinTrack.Page.Home.Review as Review
import FinTrack.Page.Home.Search as Search
import FinTrack.Page.Home.Selection as Selection
import FinTrack.Page.Home.Undo as Undo
import FinTrack.Page.Home.Waiting as WaitingPanel
import FinTrack.Part.Coupon.Read as ReadCoupon
import FinTrack.Part.Coupon.Record as RecordCoupon
import FinTrack.Part.Coupon.View as ViewCoupon
import FinTrack.Part.Months as MonthChoice
import FinTrack.Part.RecurringForm as RecurringForm
import FinTrack.Route (Page(..))
import FinTrack.Server.Accounts (Account)
import FinTrack.Server.Allowance (Allowance)
import FinTrack.Server.Batch (ReviewedEntry)
import FinTrack.Server.Batch as Batch
import FinTrack.Server.Budgets (Budgets)
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Coupons (Review)
import FinTrack.Server.Entries (Direction(..), Filter, Sheet, Transaction)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Live as Live
import FinTrack.Server.Months (Changes, Upcoming)
import FinTrack.Server.Months as Months
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Server.Remote as Remote
import FinTrack.Server.Shared as Shared
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Confirm (Question)
import FinTrack.Ui.Confirm as Confirm
import FinTrack.Ui.Dialog as Dialog
import FinTrack.Ui.Download as Download
import FinTrack.Ui.Field as Field
import FinTrack.Ui.FileKinds as FileKinds
import FinTrack.Ui.Form as Form
import FinTrack.Ui.Html (css, maybeHtml, whenHtml)
import FinTrack.Ui.Movement as Movement
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Upload as Upload
import FinTrack.Value.Calendar (Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (CategoryId, EntryId)
import FinTrack.Words.Batch as BatchWords
import FinTrack.Words.Coupons as Coupons
import FinTrack.Words.Entries as EntryWords
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Files as Files
import FinTrack.Words.Forms as Forms
import FinTrack.Words.History as History
import FinTrack.Words.Home as Words
import FinTrack.Words.Offline as Offline
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Properties as HP
import Halogen.Subscription (Emitter)
import Web.UIEvent.MouseEvent (MouseEvent)

type Shown =
  { selection :: Remote Selection
  , categories :: Remote (Array Category)
  , accounts :: Remote (Array Account)
  , filter :: Filter
  , outbox :: Outbox
  , month :: MonthShown
  }

-- | What depends on the month on the screen.
type MonthShown =
  { sheet :: Remote Sheet -- ^ the whole month
  , entries :: Remote Sheet -- ^ only what the filter lets through
  , allowance :: Remote Allowance
  , upcoming :: Remote Upcoming
  , changes :: Remote Changes
  , budgets :: Remote Budgets
  }

type State =
  { shown :: Maybe Shown
  , dates :: Dates
  , order :: Order
  , marked :: Set EntryId
  , deleted :: Array Transaction -- ^ the last ones, which can still come back
  , window :: Maybe Window
  }

data Window
  = Writing EntryForm.Origin
  | Repeating RecurringForm.Origin
  | Importing
  | Reviewing (Array ReviewedEntry)
  | Searching Filter
  | Proving Transaction
  | ReadingCoupon
  | RecordingCoupon Review
  | ViewingCoupon ViewCoupon.Input
  | Asking Question
  | Deleting (Array Transaction)

data Action
  = Follow
  | Receive Shown
  | Retry
  | Go Page MouseEvent
  | ChooseMonth String
  | AddEntry Month
  | Open Window
  | Shut
  | Use EntryForm.Use
  | Answer (Array Transaction) Confirm.Output
  | Look Filter
  | TypeDates Dates
  | ClearFilter
  | OpenCategory CategoryId
  | ChooseOrder Order
  | Mark (Set EntryId)
  | Forget -- ^ what was deleted is back
  | SendWaiting

type Slots =
  ( download :: Download.Slot
  , form :: Form.Slot EntryForm.Use String
  , question :: Confirm.Slot Unit
  , readCoupon :: ReadCoupon.Slot
  , receipt :: Receipt.Slot
  , recordCoupon :: RecordCoupon.Slot
  , review :: Review.Slot
  , search :: Search.Slot
  , selection :: Selection.Slot
  , undo :: Undo.Slot
  , upload :: Upload.Slot (Array ReviewedEntry)
  , viewCoupon :: ViewCoupon.Slot
  )

type Html = H.ComponentHTML Action Slots AppM

component :: forall query. H.Component query Unit Void AppM
component = H.mkComponent
  { initialState: \_ ->
      { shown: Nothing
      , dates: EntryList.noDates
      , order: Oldest
      , marked: Set.empty
      , deleted: []
      , window: Nothing
      }
  , render: \state -> maybeHtml state.shown (render state)
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Follow }
  }

live :: Env -> Emitter Shown
live env@{ queries } = ado
  selection <- Env.selection env
  categories <- Query.watch queries.categories unit
  accounts <- Query.watch queries.accounts unit
  filter <- Shared.watch env.filter
  outbox <- Shared.watch env.outbox
  month <- Live.switch (Remote.loaded <$> Env.selection env) (maybe (pure noMonth) (liveMonth env))
  in { selection, categories, accounts, filter, outbox, month }

noMonth :: MonthShown
noMonth =
  { sheet: Loading
  , entries: Loading
  , allowance: Loading
  , upcoming: Loading
  , changes: Loading
  , budgets: Loading
  }

liveMonth :: Env -> Selection -> Emitter MonthShown
liveMonth env@{ queries } { month, current } = ado
  sheet <- Query.watch queries.sheet { month, filter: Entries.everything }
  entries <- filteredEntries env month
  allowance <- onlyWhen (month == current) (liveAllowance env)
  upcoming <- onlyWhen (month == current) (Query.watch queries.upcoming unit)
  changes <- onlyWhen (month <= current) (Query.watch queries.changes month)
  budgets <- Query.watch queries.budgets month
  in { sheet, entries, allowance, upcoming, changes, budgets }
  where
  -- What a month does not show is not asked for.
  onlyWhen :: forall value. Boolean -> Emitter (Remote value) -> Emitter (Remote value)
  onlyWhen condition emitter = if condition then emitter else pure Loading

-- | What can be spent once the goals of the month have their part.
liveAllowance :: Env -> Emitter (Remote Allowance)
liveAllowance { queries } = Live.whenLoaded (Query.watch queries.goals unit) \{ summary } ->
  Query.watch queries.allowance summary.leftThisMonth

-- | The list does not blink while a person types what to look for.
filteredEntries :: Env -> Month -> Emitter (Remote Sheet)
filteredEntries env month = Live.keepingLast $ Live.switch (Shared.watch env.filter) \filter ->
  { subject: month, remote: _ } <$> Query.watch env.queries.sheet { month, filter }

handle :: Action -> H.HalogenM State Action Slots Void AppM Unit
handle = case _ of
  Follow -> do
    look Entries.everything
    env <- H.lift ask
    void (H.subscribe (Receive <$> live env))
  Receive shown -> do
    before <- H.gets _.shown
    H.modify_ _ { shown = Just shown }
    when (hasMoved before shown) forgetMonth
  Retry -> H.lift Env.retry
  Go page event -> liftEffect (Navigation.follow page event)
  ChooseMonth code -> MonthChoice.chosen code
  AddEntry month -> do
    today <- liftEffect Calendar.today
    openWindow (Writing (EntryForm.Blank (Movement.firstDayOf today month)))
  Open window -> openWindow window
  Shut -> H.modify_ _ { window = Nothing }
  Use use -> continueWith use
  Answer _ Confirm.Closed -> H.modify_ _ { window = Nothing }
  Answer entries Confirm.Confirmed ->
    H.modify_ _ { window = Nothing, marked = Set.empty, deleted = entries }
  Look filter -> look filter
  TypeDates dates -> do
    H.modify_ _ { dates = dates }
    filters <- H.lift (asks _.filter)
    liftEffect $ Shared.modify
      _ { from = EntryList.wholeDay dates.from, to = EntryList.wholeDay dates.to }
      filters
  ClearFilter -> forgetFilter
  OpenCategory category -> do
    forgetFilter
    look Entries.everything { category = Just category, direction = Just Expense }
    liftEffect (Dialog.focusOn entriesId) -- which also brings them into view
  ChooseOrder order -> H.modify_ _ { order = order }
  Mark marked -> H.modify_ _ { marked = marked }
  Forget -> H.modify_ _ { deleted = [] }
  SendWaiting -> H.lift Delivery.deliverAll

openWindow :: Window -> H.HalogenM State Action Slots Void AppM Unit
openWindow window = H.modify_ _ { window = Just window }

look :: Filter -> H.HalogenM State Action Slots Void AppM Unit
look filter = H.lift (asks _.filter) >>= liftEffect <<< Shared.write filter

forgetFilter :: H.HalogenM State Action Slots Void AppM Unit
forgetFilter = do
  H.modify_ _ { dates = EntryList.noDates }
  look Entries.everything

-- | What a person was doing with the entries of a month does not follow them to another.
forgetMonth :: H.HalogenM State Action Slots Void AppM Unit
forgetMonth = do
  H.modify_ _ { marked = Set.empty, order = Oldest }
  forgetFilter

hasMoved :: Maybe Shown -> Shown -> Boolean
hasMoved before now = fromMaybe false (notEq <$> (monthOf =<< before) <*> monthOf now)
  where
  monthOf = map _.month <<< Remote.loaded <<< _.selection

continueWith :: EntryForm.Use -> H.HalogenM State Action Slots Void AppM Unit
continueWith = case _ of
  EntryForm.Copy entry -> do
    openWindow (Writing (EntryForm.Copied entry))
    -- The button is gone, and the day is what a copy changes the most.
    liftEffect (Dialog.focusOn (Field.identifier Date))
  EntryForm.Repeat { id } typed -> openWindow $ Repeating $ RecurringForm.Repeating
    { entry: id, movement: Entries.movementOf typed, date: typed.date }

render :: State -> Shown -> Html
render state shown = Page.loaded Retry shown.selection \selection ->
  [ Page.title Words.title
      [ MonthChoice.picker ChooseMonth selection
      , Button.view (Button.secondary Coupons.title (Open ReadingCoupon))
      , Button.view (Button.secondary BatchWords.importFile (Open Importing))
      , Button.view (Button.primary EntryWords.add (AddEntry selection.month))
      ]
  , WaitingPanel.panel waitingActions shown.outbox
  , Page.loaded Retry shown.categories \categories ->
      [ Page.loaded Retry shown.month.sheet (monthPanels state shown selection categories)
      , maybeHtml state.window (viewWindow categories)
      ]
  ]

waitingActions :: WaitingPanel.Actions Action
waitingActions =
  { send: SendWaiting
  , edit: Open <<< Writing <<< EntryForm.Kept
  , discard: Open <<< Asking <<< discarding
  }

monthPanels :: State -> Shown -> Selection -> Array Category -> Sheet -> Array Html
monthPanels state shown selection categories sheet =
  [ whenHtml sheet.closed \_ -> HH.p [ css "month-closed" ] [ HH.text Words.closed ]
  , Overview.summaryFigures sheet.summary
  , whenHtml (sheet.count > 0) \_ -> monthActions sheet
  , whenHtml (sheet.month == selection.current) \_ -> AllowancePanel.panel Retry allowance
  , whenHtml (sheet.month == selection.current) \_ ->
      Overview.upcoming { retry: Retry, accountsLink } shown.accounts upcoming
  , Overview.spending OpenCategory categories sheet.spending
  , whenHtml (sheet.month <= selection.current) \_ -> Overview.changes Retry categories changes
  , Overview.pressure { retry: Retry, choose: OpenCategory } budgets
  , entriesPanel state shown selection categories sheet
  ]
  where
  { allowance, upcoming, changes, budgets } = shown.month
  accountsLink text = Navigation.link Go Accounts [] [ HH.text text ]

monthActions :: Sheet -> Html
monthActions { month, closed } = HH.div [ css "month-actions" ]
  [ Button.view (Button.secondary question.title (Open (Asking question)))
  , Download.button
      { label: Files.exportSheet
      , path: Months.filePath month
      , name: History.monthFileName (Calendar.monthText month)
      }
  , Download.button
      { label: Files.report
      , path: Months.reportPath month
      , name: History.monthReportName (Calendar.monthText month)
      }
  ]
  where
  name = Calendar.formatMonth month
  question
    | closed =
        { title: History.reopen
        , text: History.reopenQuestion name
        , confirm: History.reopen
        , change: Env.send (Months.reopen month)
        }
    | otherwise =
        { title: History.close
        , text: History.closeQuestion name
        , confirm: History.close
        , change: Env.send (Months.close month)
        }

entriesId :: String
entriesId = "entries"

entriesPanel :: State -> Shown -> Selection -> Array Category -> Sheet -> Html
entriesPanel state shown selection categories sheet =
  Page.panelWith [ HP.id entriesId ] { title: EntryWords.title, actions: [] }
    [ EntryList.filterBar
        { filter
        , dates: state.dates
        , order: state.order
        , categories
        , accounts: known
        , change: Look
        , typeDates: TypeDates
        , chooseOrder: ChooseOrder
        , clear: ClearFilter
        , searchEveryMonth: Open (Searching filter)
        }
    , maybeHtml (Remote.loaded entries) \{ tags } ->
        EntryList.tagBar (\tag -> Look filter { tag = tag }) filter.tag tags
    , Page.loaded Retry entries (entryLines state shown categories sheet)
    , whenHtml (not (Set.isEmpty state.marked) && not sheet.closed) \_ -> Selection.bar
        { marked: map _.id marked, categories, accounts: known }
        case _ of
          Selection.Finished -> Mark Set.empty
          Selection.Delete -> Open (Deleting marked)
    , whenHtml (Set.isEmpty state.marked && not (Array.null deleted)) \_ ->
        Undo.note deleted \Undo.Restored -> Forget
    ]
  where
  { filter, month: { entries } } = shown
  known = fromMaybe [] (Remote.loaded shown.accounts)
  deleted = deletedHere selection state.deleted
  -- Only what the person sees: a filter hides the other marked ones.
  marked = Array.filter (\{ id } -> Set.member id state.marked)
    (maybe [] _.transactions (Remote.loaded entries))

entryLines :: State -> Shown -> Array Category -> Sheet -> Sheet -> Array Html
entryLines { order, marked } { accounts } categories { closed } { transactions, count }
  | Array.null transactions =
      [ Page.empty (if count == 0 then EntryWords.empty else EntryWords.noMatch) ]
  | otherwise =
      [ EntryList.table
          { mark: Mark
          , edit: Open <<< Writing <<< EntryForm.Existing
          , prove: Open <<< Proving
          , viewItems: \{ id } -> Open (ViewingCoupon { entry: id, closed })
          , delete: Open <<< Deleting <<< Array.singleton
          }
          { categories, accounts, closed, marked }
          (Order.apply order transactions)
      , HH.p [ css "count" ]
          [ HH.text (EntryWords.count (Array.length transactions) count) ]
      ]

-- | What was deleted from the month on the screen. A month that lost its last entry is
-- | gone: the page then shows another one, where the person can still change their mind.
deletedHere :: Selection -> Array Transaction -> Array Transaction
deletedHere { month, months } deleted = case Array.head deleted of
  Just { date } | isOf (Calendar.monthOf date) -> deleted
  _ -> []
  where
  isOf from = from == month || not (from `elem` months)

viewWindow :: Array Category -> Window -> Html
viewWindow categories = case _ of
  Writing origin -> Form.open "entry" (EntryForm.form categories origin) afterForm
  Repeating origin -> Form.open "repetition" (RecurringForm.form categories origin) afterForm
  Importing -> Upload.window importing case _ of
    Upload.Closed -> Shut
    Upload.Sent entries -> Open (Reviewing entries)
  Reviewing entries -> Review.open { entries, categories } (const Shut)
  Searching filter -> Search.open { filter, categories } (const Shut)
  Proving entry -> Receipt.open entry (const Shut)
  ReadingCoupon -> ReadCoupon.open case _ of
    ReadCoupon.Closed -> Shut
    ReadCoupon.Read review -> Open (RecordingCoupon review)
  RecordingCoupon review -> RecordCoupon.open { review, categories } (const Shut)
  ViewingCoupon input -> ViewCoupon.open input (const Shut)
  Asking question -> Confirm.ask question (const Shut)
  Deleting entries -> Confirm.ask (deletion entries) (Answer entries)
  where
  afterForm = case _ of
    Form.Closed -> Shut
    Form.Used use -> Use use

importing :: Upload.Upload (Array ReviewedEntry)
importing =
  { title: BatchWords.title
  , note: BatchWords.note
  , files:
      { accept: FileKinds.statement
      , isMultiple: true
      , confirm: BatchWords.review
      , send: Env.attempt <<< Batch.review
      }
  }

discarding :: Waiting -> Question
discarding { key, entry } =
  { title: Offline.discardTitle
  , text: Offline.discardQuestion (Names.entry entry)
  , confirm: Offline.discard
  , change: do
      outbox <- asks _.outbox
      Right <$> liftEffect (Outbox.drop key outbox)
  }

deletion :: Array Transaction -> Question
deletion entries =
  { title: EntryWords.deleteTitle
  , text: case entries of
      [ { description, date, amount } ] ->
        EntryWords.deleteQuestion description (Calendar.formatDay date) (Cents.format amount)
      many -> EntryWords.deleteManyQuestion (Array.length many)
  , confirm: Forms.delete
  , change: Env.send (Entries.remove (map _.id entries))
  }
