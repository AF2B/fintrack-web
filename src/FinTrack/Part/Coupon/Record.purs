-- | Records a coupon that was read, in an entry that exists or in a new one.
module FinTrack.Part.Coupon.Record
  ( Input
  , Output(..)
  , Slot
  , open
  ) where

import Prelude

import Control.Alt ((<|>))
import Control.Monad.Reader (ask)
import Data.Array as Array
import Data.Either (Either(..))
import Data.Foldable (for_)
import Data.Maybe (Maybe(..), fromMaybe, isNothing, maybe)
import Data.String as String
import Effect.Class (liftEffect)
import FinTrack.Env (AppM)
import FinTrack.Env as Env
import FinTrack.Part.Coupon.Items as Items
import FinTrack.Server.Accounts (Account)
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Coupons (Coupon, Review)
import FinTrack.Server.Coupons as Coupons
import FinTrack.Server.Entries (Direction(..), Entry, Movement, Transaction)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Failure (Failure)
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Server.Remote as Remote
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Dialog as Dialog
import FinTrack.Ui.Field (Refused)
import FinTrack.Ui.Field as Field
import FinTrack.Ui.Form as Form
import FinTrack.Ui.Html (css, maybeHtml, whenHtml)
import FinTrack.Ui.Movement as Movement
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Progress (Progress(..))
import FinTrack.Ui.Progress as Progress
import FinTrack.Ui.Typed (Checked, Typed)
import FinTrack.Ui.Typed as Typed
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (EntryId, RequestKey)
import FinTrack.Value.Id as Id
import FinTrack.Words.Coupons as Words
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Forms as Forms
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Record as Record
import Type.Proxy (Proxy(..))
import Web.Event.Event (Event)
import Web.Event.Event as Event

type Input = { review :: Review, categories :: Array Category }

data Output = Closed

type Slot = forall query. H.Slot query Output Unit

-- | The entry that receives the items.
type Place = { id :: EntryId, date :: Day }

type State =
  { input :: Input
  , accounts :: Remote (Array Account)
  , key :: Maybe RequestKey
  , chosen :: Maybe EntryId -- ^ nothing for a new entry
  , created :: Maybe Place -- ^ the new entry, when only its items failed
  , invalid :: Refused
  , progress :: Progress
  }

data Action
  = Open
  | Leave
  | ShowAccounts (Remote (Array Account))
  | Choose String
  | Submit Event

type Html = H.ComponentHTML Action Form.Parts AppM

open
  :: forall action slots
   . Input
  -> (Output -> action)
  -> H.ComponentHTML action (recordCoupon :: Slot | slots) AppM
open = HH.slot (Proxy @"recordCoupon") unit component

component :: forall query. H.Component query Input Output AppM
component = H.mkComponent
  { initialState
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Open }
  }

initialState :: Input -> State
initialState input =
  { input
  , accounts: Loading
  , key: Nothing
  , chosen: _.id <$> Array.head input.review.similar
  , created: Nothing
  , invalid: []
  , progress: Idle
  }

handle :: Action -> H.HalogenM State Action Form.Parts Output AppM Unit
handle = case _ of
  Open -> do
    Dialog.open
    { queries } <- H.lift ask
    void (H.subscribe (ShowAccounts <$> Query.watch queries.accounts unit))
    key <- liftEffect Id.fresh
    H.modify_ _ { key = Just key }
  Leave -> leave
  ShowAccounts accounts -> H.modify_ _ { accounts = accounts }
  Choose code -> H.modify_ \state ->
    state { chosen = _.id <$> Array.find ((_ == code) <<< Id.toText <<< _.id) state.input.review.similar }
  Submit event -> do
    liftEffect (Event.preventDefault event)
    state <- H.get
    let { coupon } = state.input.review
    case placeOf state of
      Just place -> Progress.track (Env.send (Coupons.save place.id coupon)) \_ -> finish place.date
      Nothing -> for_ state.key \key -> Form.withTyped readEntry (recordNew key coupon)

-- | Records the entry and then its items. When only the items fail, trying again goes to
-- | the entry that was created.
recordNew :: RequestKey -> Coupon -> Entry -> H.HalogenM State Action Form.Parts Output AppM Unit
recordNew key coupon entry = Progress.track createAndSave \{ place, result } -> case result of
  Right _ -> finish entry.date
  Left failure -> H.modify_ _ { created = Just place, progress = Broken failure }
  where
  createAndSave :: AppM (Either Failure { place :: Place, result :: Either Failure Unit })
  createAndSave = do
    created <- Env.attempt (Entries.create key entry)
    case created of
      Left failure -> pure (Left failure)
      Right id -> do
        result <- Env.send (Coupons.save id coupon)
        pure (Right { place: { id, date: entry.date }, result })

-- | Shows where the coupon went.
finish :: Day -> H.HalogenM State Action Form.Parts Output AppM Unit
finish date = H.lift (Env.chooseMonth (Calendar.monthOf date)) *> leave

leave :: H.HalogenM State Action Form.Parts Output AppM Unit
leave = Dialog.close *> H.raise Closed

readEntry :: Typed -> Checked Entry
readEntry typed = ado
  movement <- Movement.read typed
  date <- Typed.day Date typed
  in Record.merge movement { date }

placeOf :: State -> Maybe Place
placeOf { input, chosen, created } = created <|> (place <$> similar)
  where
  similar = Array.find ((_ == chosen) <<< Just <<< _.id) input.review.similar

  place :: Transaction -> Place
  place { id, date } = { id, date }

render :: State -> Html
render state@{ input: { review: { coupon, recorded } } } = Dialog.view
  { title: Words.titleOf coupon.store, size: Dialog.Wide, leave: Leave }
  ( [ HH.p [ css "coupon-summary" ]
        [ HH.text (Words.summary (Calendar.formatDay coupon.date) (Cents.format coupon.total)) ]
    , HH.details [ css "coupon-items" ]
        [ HH.summary_ [ HH.text (Words.items (Array.length coupon.items)) ]
        , Items.table coupon.items
        ]
    ] <> maybe [ form state ] alreadyRecorded recorded
  )

alreadyRecorded :: Transaction -> Array Html
alreadyRecorded { description, date } =
  [ HH.p_ [ HH.text (Words.recorded description (Calendar.formatDay date)) ]
  , HH.div [ css "buttons" ] [ Button.view (Button.secondary Forms.close Leave) ]
  ]

form :: State -> Html
form state@{ input: { review: { similar } }, created, progress, invalid } =
  HH.form [ HP.ref Form.formRef, css "form", HE.onSubmit Submit ]
    [ HH.div [ css "form-fields" ]
        [ maybeHtml created \_ -> HH.p_ [ HH.text Words.itemsLeft ]
        , whenHtml (isNothing created && not (Array.null similar)) \_ -> entryChoice state
        , whenHtml (isNothing (placeOf state)) \_ -> newEntry state.input refused
        ]
    , maybeHtml (Progress.failureOf progress) Page.failure
    , HH.div [ css "buttons" ]
        [ Button.view (Button.secondary Forms.cancel Leave)
        , Button.view ((Button.submit label) { isDisabled = isRunning })
        ]
    ]
  where
  refused = invalid <> Progress.refusedFields progress
  isRunning = Progress.isRunning progress
  label = if isRunning then Forms.saving else Words.save

newEntry :: Input -> Refused -> Html
newEntry { review: { coupon, category }, categories } refused = Movement.draw
  { initial: Just initial
  , categories
  , amountLabel: Fields.label Amount
  , moment: [ Field.day (Field.named Date refused) coupon.date ]
  , refused
  }
  where
  usualCategory = _.id <$> Array.head (Names.selectableCategories Nothing categories)

  initial :: Movement
  initial =
    { description: String.take Movement.descriptionLimit coupon.store
    , category: fromMaybe (Id.fromText "") (category <|> usualCategory)
    , direction: Expense
    , amount: coupon.total
    , note: ""
    , account: Nothing
    }

-- | The entry that receives the items: one that seems to be of the same purchase, or a
-- | new one.
entryChoice :: forall widget. State -> HH.HTML widget Action
entryChoice { input: { review: { similar } }, accounts, chosen } =
  Field.select ((Field.named Transaction []) { note = Words.similarNote <$ chosen })
    (maybe "" Id.toText chosen)
    [ HE.onValueChange Choose ]
    (map option similar <> [ { value: "", label: Words.newEntry } ])
  where
  option { id, description, date, account } =
    { value: Id.toText id
    , label: Words.entryOption description (Calendar.formatDay date) (accountName account)
    }
  accountName account = fromMaybe "" do
    id <- account
    known <- Remote.loaded accounts
    _.name <$> Array.find ((_ == id) <<< _.id) known
