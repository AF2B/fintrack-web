-- | Lists the entries of a file before they are recorded. What the person seems to have
-- | already starts out.
module FinTrack.Page.Home.Review
  ( Input
  , Output(..)
  , Slot
  , open
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Array as Array
import Data.Foldable (for_)
import Data.Maybe (Maybe(..), fromMaybe, isJust, isNothing, maybe)
import Data.Tuple (Tuple(..), fst)
import Effect.Class (liftEffect)
import FinTrack.Env (AppM)
import FinTrack.Env as Env
import FinTrack.Page.Home.UnknownAccounts as UnknownAccounts
import FinTrack.Server.Accounts (Account)
import FinTrack.Server.Batch (ReviewedEntry)
import FinTrack.Server.Batch as Batch
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Server.Remote as Remote
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Dialog as Dialog
import FinTrack.Ui.Html (classes, css, detail, maybeHtml, whenHtml)
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Progress (Progress(..))
import FinTrack.Ui.Progress as Progress
import FinTrack.Ui.Table as Table
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Id (AccountId, CategoryId, RequestKey)
import FinTrack.Value.Id as Id
import FinTrack.Words.Accounts as Accounts
import FinTrack.Words.Batch as Words
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Forms as Forms
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Halogen.HTML.Properties.ARIA as ARIA
import Type.Proxy (Proxy(..))

type Input = { entries :: Array ReviewedEntry, categories :: Array Category }

data Output = Closed

type Slot = forall query. H.Slot query Output Unit

type Line = { entry :: ReviewedEntry, isChosen :: Boolean }

type State =
  { categories :: Array Category
  , accounts :: Remote (Array Account)
  , lines :: Array Line
  , shown :: Int -- ^ how many lines are on the screen
  , account :: AccountChoice
  , key :: Maybe RequestKey
  , progress :: Progress
  }

-- | The account that receives the entries.
data AccountChoice
  = FromFile -- ^ the one that the file tells for each entry
  | Every (Maybe AccountId)

derive instance Eq AccountChoice

data Action
  = Open
  | ShowAccounts (Remote (Array Account))
  | Choose Int Boolean
  | ChooseAll Boolean
  | Recategorize ReviewedEntry String
  | ChooseAccount String
  | PutIn UnknownAccounts.Output
  | ShowMore
  | Save
  | Leave

type Slots = (unknownAccounts :: UnknownAccounts.Slot)

type Html = H.ComponentHTML Action Slots AppM

open
  :: forall action slots
   . Input
  -> (Output -> action)
  -> H.ComponentHTML action (review :: Slot | slots) AppM
open = HH.slot (Proxy @"review") unit component

component :: forall query. H.Component query Input Output AppM
component = H.mkComponent
  { initialState
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Open }
  }

initialState :: Input -> State
initialState { entries, categories } =
  { categories
  , accounts: Loading
  , lines
  , shown: pageSize
  , account: if hasAccounts lines then FromFile else Every Nothing
  , key: Nothing
  , progress: Idle
  }
  where
  lines = map line entries
  line entry = { entry, isChosen: not entry.closed && isNothing entry.repeats }

-- | How many lines are drawn at a time: a year of statements has thousands.
pageSize :: Int
pageSize = 100

hasAccounts :: Array Line -> Boolean
hasAccounts = Array.any (isJust <<< _.entry.account)

handle :: Action -> H.HalogenM State Action Slots Output AppM Unit
handle = case _ of
  Open -> do
    Dialog.open
    { queries } <- H.lift ask
    void (H.subscribe (ShowAccounts <$> Query.watch queries.accounts unit))
    key <- liftEffect Id.fresh
    H.modify_ _ { key = Just key }
  ShowAccounts accounts -> H.modify_ _ { accounts = accounts }
  Choose place isChosen -> H.modify_ \state -> state
    { lines = fromMaybe state.lines (Array.modifyAt place _ { isChosen = isChosen } state.lines) }
  ChooseAll isChosen -> changeLines \line -> line { isChosen = isChosen && not line.entry.closed }
  Recategorize entry code -> changeLines (recategorize entry (Id.fromText code))
  ChooseAccount code -> H.modify_ _ { account = accountChoiceOf code }
  PutIn (UnknownAccounts.Created account) -> do
    changeLines \line -> line { entry = putIn account line.entry }
    H.modify_ _ { account = FromFile }
  ShowMore -> H.modify_ \state -> state { shown = state.shown + pageSize }
  Save -> do
    state <- H.get
    let chosen = chosenEntries state
    for_ state.key \key ->
      Progress.track (Env.send (Batch.record key (map Entries.entryOf chosen))) \_ -> do
        -- The services sort them by day.
        for_ (Array.last chosen) \{ date } -> H.lift (Env.chooseMonth (Calendar.monthOf date))
        handle Leave
  Leave -> Dialog.close *> H.raise Closed

changeLines :: (Line -> Line) -> H.HalogenM State Action Slots Output AppM Unit
changeLines change = H.modify_ \state -> state { lines = map change state.lines }

-- | The same shop is usually of the same category.
recategorize :: ReviewedEntry -> CategoryId -> Line -> Line
recategorize { description, direction } category line
  | line.entry.description == description && line.entry.direction == direction =
      line { entry = line.entry { category = category } }
  | otherwise = line

-- | Puts an entry in the account that was created for it.
putIn :: { name :: String, id :: AccountId } -> ReviewedEntry -> ReviewedEntry
putIn { name, id } entry = case entry.unknownAccount of
  Just unknown | UnknownAccounts.isSameName unknown.name name ->
    entry { account = Just id, note = unknown.note, unknownAccount = Nothing }
  _ -> entry

chosenEntries :: State -> Array ReviewedEntry
chosenEntries { lines, account } = map (inAccount account <<< _.entry) (Array.filter _.isChosen lines)

inAccount :: AccountChoice -> ReviewedEntry -> ReviewedEntry
inAccount choice entry = case choice of
  FromFile -> entry
  Every account -> entry { account = account }

accountCode :: AccountChoice -> String
accountCode = case _ of
  FromFile -> fromFileCode
  Every account -> maybe "" Id.toText account

accountChoiceOf :: String -> AccountChoice
accountChoiceOf code
  | code == fromFileCode = FromFile
  | code == "" = Every Nothing
  | otherwise = Every (Just (Id.fromText code))

fromFileCode :: String
fromFileCode = "file"

render :: State -> Html
render state@{ lines, shown, progress } = Dialog.view
  { title: Words.reviewTitle, size: Dialog.Wide, leave: Leave }
  [ notes (map _.entry lines)
  , whenHtml (not (Array.null unknown)) \_ -> UnknownAccounts.offer unknown PutIn
  , accountChoice state
  , table state
  , whenHtml (hidden > 0) \_ -> HH.div [ css "review-more" ]
      [ Button.view (Button.quiet (Words.more (min hidden pageSize)) ShowMore) ]
  , HH.p [ css "count" ] [ HH.text (Words.count chosen (Array.length lines)) ]
  , maybeHtml (Progress.failureOf progress) Page.failure
  , HH.div [ css "buttons" ]
      [ Button.view (Button.secondary Forms.cancel Leave)
      , Button.view ((Button.primary label Save) { isDisabled = chosen == 0 || isRunning })
      ]
  ]
  where
  unknown = UnknownAccounts.namesOf (map _.entry lines)
  hidden = Array.length lines - shown
  chosen = Array.length (Array.filter _.isChosen lines)
  isRunning = Progress.isRunning progress
  label = if isRunning then Forms.saving else Words.save chosen

notes :: Array ReviewedEntry -> Html
notes entries = HH.div [ css "review-notes" ]
  [ whenHtml (repeated > 0) \_ -> HH.p_ [ HH.text (Words.repeated repeated) ]
  , whenHtml (closed > 0) \_ -> HH.p_ [ HH.text (Words.closed closed) ]
  , HH.p_ [ HH.text Words.reviewNote ]
  ]
  where
  closed = Array.length (Array.filter _.closed entries)
  repeated = Array.length (Array.filter (\entry -> not entry.closed && isJust entry.repeats) entries)

accountChoice :: State -> Html
accountChoice { accounts, lines, account } =
  whenHtml (isFileTelling || not (Array.null known)) \_ -> HH.label [ css "review-account" ]
    [ HH.text Accounts.ofStatement
    , HH.select
        [ classes [ "compact-select", "review-account-choice" ], HE.onValueChange ChooseAccount ]
        (map option choices)
    ]
  where
  isFileTelling = hasAccounts lines
  known = Names.selectableAccounts Nothing (fromMaybe [] (Remote.loaded accounts))
  choices =
    (if isFileTelling then [ { choice: FromFile, label: Accounts.fromFile } ] else [])
      <> [ { choice: Every Nothing, label: Accounts.none } ]
      <> map (\{ id, name } -> { choice: Every (Just id), label: name }) known
  option { choice, label } = HH.option
    [ HP.value (accountCode choice), HP.selected (choice == account) ]
    [ HH.text label ]

table :: State -> Html
table { categories, accounts, lines, shown, account } = Table.view look
  [ Table.controlled "" [ chooseAll ] chooseOne
  , Table.date (Fields.label Date) \line -> [ HH.text (dateOf line) ]
  , Table.words (Fields.label Description) (description <<< entryOf)
  , Table.text (Fields.label Category) \line -> [ categoryChoice categories (entryOf line) ]
  , Table.number (Fields.label Amount) \line -> [ HH.text (Names.amount (entryOf line)) ]
  ]
  (Array.take shown (Array.mapWithIndex Tuple lines))
  where
  -- The lines never move, and two of them can be equal.
  look = (Table.plain (show <<< fst))
    { frame = [ "table-frame", "table-tall" ]
    , line = \(Tuple _ { isChosen }) -> if isChosen then [] else [ "review-left" ]
    }
  entryOf (Tuple _ { entry }) = inAccount account entry
  dateOf = Calendar.formatDay <<< _.date <<< entryOf

  selectable = Array.filter (not <<< _.entry.closed) lines
  chooseAll = HH.input
    [ HP.type_ HP.InputCheckbox
    , css "table-check"
    , ARIA.label Words.all
    , HP.checked (not (Array.null selectable) && Array.all _.isChosen selectable)
    , HP.disabled (Array.null selectable)
    , HE.onChecked ChooseAll
    ]
  chooseOne line@(Tuple place { entry, isChosen }) =
    [ HH.input
        [ HP.type_ HP.InputCheckbox
        , css "table-check"
        , ARIA.label (Words.choose entry.description (dateOf line))
        , HP.checked isChosen
        , HP.disabled entry.closed
        , HE.onChecked (Choose place)
        ]
    ]

  description entry =
    [ HH.text entry.description
    , Names.accountDetail accounts entry.account
    , whenHtml entry.closed \_ -> detail [ HH.text Words.closedMonth ]
    , maybeHtml entry.repeats \other -> detail [ HH.text (Words.repeats other) ]
    , whenHtml (entry.note /= "") \_ -> detail [ HH.text entry.note ]
    ]

categoryChoice :: Array Category -> ReviewedEntry -> Html
categoryChoice categories entry = HH.select
  [ classes [ "compact-select", "review-category" ]
  , ARIA.label (Words.categoryOf entry.description (Calendar.formatDay entry.date))
  , HP.disabled entry.closed
  , HE.onValueChange (Recategorize entry)
  ]
  (map option (Names.selectableCategories (Just entry.category) categories))
  where
  option category = HH.option
    [ HP.value (Id.toText category.id), HP.selected (category.id == entry.category) ]
    [ HH.text (Names.option category (Names.category categories category.id)) ]
