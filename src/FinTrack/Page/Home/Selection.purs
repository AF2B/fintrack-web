-- | What a person can do to every marked entry.
module FinTrack.Page.Home.Selection
  ( Input
  , Output(..)
  , Slot
  , bar
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), isNothing)
import FinTrack.Env (AppM)
import FinTrack.Env as Env
import FinTrack.Server.Accounts (Account)
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Http (Request)
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Html (css, maybeHtml, whenHtml)
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Progress (Progress(..))
import FinTrack.Ui.Progress as Progress
import FinTrack.Value.Id (AccountId, CategoryId, EntryId)
import FinTrack.Value.Id as Id
import FinTrack.Words.Accounts as Accounts
import FinTrack.Words.Entries as Words
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Forms as Forms
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Halogen.HTML.Properties.ARIA as ARIA
import Type.Proxy (Proxy(..))

type Input =
  { marked :: Array EntryId -- ^ marked entries that are on the screen
  , categories :: Array Category
  , accounts :: Array Account
  }

data Output
  = Finished -- ^ nothing needs to be marked anymore
  | Delete

type Slot = forall query. H.Slot query Output Unit

type State = { input :: Input, destination :: Maybe Destination, progress :: Progress }

-- | Where the marked entries can go.
data Destination
  = ToCategory CategoryId
  | ToAccount (Maybe AccountId)

derive instance Eq Destination

type Choice = { destination :: Destination, label :: String }

data Action
  = Receive Input
  | Choose String
  | Move Destination
  | Unmark
  | AskToDelete

bar
  :: forall action slots
   . Input
  -> (Output -> action)
  -> H.ComponentHTML action (selection :: Slot | slots) AppM
bar = HH.slot (Proxy @"selection") unit component

component :: forall query. H.Component query Input Output AppM
component = H.mkComponent
  { initialState: \input -> { input, destination: Nothing, progress: Idle }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, receive = Just <<< Receive }
  }

handle :: forall slots. Action -> H.HalogenM State Action slots Output AppM Unit
handle = case _ of
  Receive input -> H.modify_ \state -> state
    { input = input, progress = progressAfter state.input.marked input.marked state.progress }
  Choose code -> H.modify_ \state -> state
    { destination = Array.find ((_ == code) <<< destinationCode) (destinationsOf state.input) }
  Move destination -> do
    { input: { marked } } <- H.get
    Progress.track (Env.send (moveTo destination marked)) \_ -> H.raise Finished
  Unmark -> H.raise Finished
  AskToDelete -> H.raise Delete

-- | What failed was about the entries that were marked before.
progressAfter :: Array EntryId -> Array EntryId -> Progress -> Progress
progressAfter before now = case _ of
  Idle -> Idle
  Running -> Running
  Broken failure -> if before == now then Broken failure else Idle

moveTo :: Destination -> Array EntryId -> Request Unit
moveTo = case _ of
  ToCategory category -> Entries.recategorize category
  ToAccount account -> Entries.assign account

destinationCode :: Destination -> String
destinationCode = case _ of
  ToCategory category -> "category:" <> Id.toText category
  ToAccount (Just account) -> "account:" <> Id.toText account
  ToAccount Nothing -> "account:"

destinationsOf :: Input -> Array Destination
destinationsOf input = map _.destination (categoryChoices input <> accountChoices input)

categoryChoices :: Input -> Array Choice
categoryChoices { categories } = map choice (Names.selectableCategories Nothing categories)
  where
  choice { id } = { destination: ToCategory id, label: Names.category categories id }

-- | Who has no account does not see them.
accountChoices :: Input -> Array Choice
accountChoices { accounts } = case Names.selectableAccounts Nothing accounts of
  [] -> []
  known -> [ { destination: ToAccount Nothing, label: Accounts.none } ] <> map choice known
  where
  choice { id, name } = { destination: ToAccount (Just id), label: name }

render :: forall widget. State -> HH.HTML widget Action
render { input, destination, progress } = HH.div [ css "selection" ]
  [ HH.div [ css "selection-row" ]
      [ HH.output [ css "selection-count" ] [ HH.text (Words.marked (Array.length input.marked)) ]
      , HH.select [ css "compact-select", ARIA.label Words.moveTo, HE.onValueChange Choose ]
          [ HH.option [ HP.value "", HP.selected (isNothing destination) ] [ HH.text Words.moveTo ]
          , group Category (categoryChoices input)
          , group Account (accountChoices input)
          ]
      , Button.view moveButton
      , whenHtml (not isEmpty) \_ -> Button.view
          ((Button.danger Forms.delete AskToDelete) { accessible = Words.deleteMarked })
      , Button.view (Button.quiet Words.unmark Unmark)
      ]
  , maybeHtml (Progress.failureOf progress) Page.failure
  ]
  where
  isEmpty = Array.null input.marked
  moveButton = case destination of
    Just known -> (Button.secondary Words.move (Move known))
      { isDisabled = isEmpty || Progress.isRunning progress }
    Nothing -> (Button.secondary Words.move Unmark) { isDisabled = true }
  group field choices = whenHtml (not (Array.null choices)) \_ ->
    HH.optgroup [ HP.attr (HH.AttrName "label") (Fields.label field) ] (map option choices)
  option choice = HH.option
    [ HP.value (destinationCode choice.destination)
    , HP.selected (Just choice.destination == destination)
    ]
    [ HH.text choice.label ]
