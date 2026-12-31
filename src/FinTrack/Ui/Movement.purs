-- | The fields of money that comes in or goes out, whenever it happens. The description of
-- | a new one suggests its category, until the person chooses it.
module FinTrack.Ui.Movement
  ( Input
  , Slot
  , descriptionLimit
  , draw
  , firstDayOf
  , noteLimit
  , read
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe, isJust, maybe)
import Data.String as String
import FinTrack.Env (AppM)
import FinTrack.Env as Env
import FinTrack.Server.Accounts (Account)
import FinTrack.Server.Categories (Category, Suggestion)
import FinTrack.Server.Categories as Categories
import FinTrack.Server.Entries (Direction(..), Movement)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Server.Remote as Remote
import FinTrack.Ui.Field (Refused)
import FinTrack.Ui.Field as Field
import FinTrack.Ui.Html (Plain, css)
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Typed (Checked, Typed)
import FinTrack.Ui.Typed as Typed
import FinTrack.Value.Calendar (Day, Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Id (CategoryId)
import FinTrack.Value.Id as Id
import FinTrack.Words.Entries as Words
import FinTrack.Words.Fields (Field(..))
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Events as HE
import Halogen.HTML.Properties as HP
import Type.Proxy (Proxy(..))

type Input =
  { initial :: Maybe Movement -- ^ what the fields start with; nothing for a new one
  , categories :: Array Category
  , amountLabel :: String
  , moment :: Array Plain -- ^ the fields that say when it happens
  , refused :: Refused
  }

type Slot = forall query. H.Slot query Void Unit

type State =
  { input :: Input
  , accounts :: Remote (Array Account)
  , description :: String -- ^ the last one that a suggestion was asked for
  , category :: Maybe CategoryId
  , direction :: Direction
  , origin :: Origin
  }

-- | Where the category and the direction came from.
data Origin
  = Usual
  | Suggested
  | Chosen

derive instance Eq Origin

data Action
  = Follow
  | Receive Input
  | ShowAccounts (Remote (Array Account))
  | Describe String
  | ChooseCategory String
  | ChooseDirection String

draw :: forall action slots. Input -> H.ComponentHTML action (movement :: Slot | slots) AppM
draw = HH.slot_ (Proxy @"movement") unit component

read :: Typed -> Checked Movement
read typed = ado
  amount <- Typed.amount Amount typed
  direction <- Typed.choice Entries.directions Entries.directionCode Direction typed
  in
    { description: Typed.text Description typed
    , category: Typed.category Category typed
    , direction
    , amount
    , note: Typed.text Note typed
    , account: Typed.account Account typed
    }

-- | The day where something new of a month starts: today, in the current one.
firstDayOf :: Day -> Month -> Day
firstDayOf today month
  | Calendar.monthOf today == month = today
  | otherwise = Calendar.firstDay month

component :: forall query. H.Component query Input Void AppM
component = H.mkComponent
  { initialState
  , render
  , eval: H.mkEval H.defaultEval
      { handleAction = handle, initialize = Just Follow, receive = Just <<< Receive }
  }

initialState :: Input -> State
initialState input =
  { input
  , accounts: Loading
  , description: ""
  , category: maybe (_.id <$> Array.head (selectable input)) (Just <<< _.category) input.initial
  , direction: maybe Expense _.direction input.initial
  , origin: if isJust input.initial then Chosen else Usual
  }

selectable :: Input -> Array Category
selectable { initial, categories } = Names.selectableCategories (_.category <$> initial) categories

handle :: Action -> H.HalogenM State Action () Void AppM Unit
handle = case _ of
  Follow -> do
    { queries } <- H.lift ask
    void (H.subscribe (ShowAccounts <$> Query.watch queries.accounts unit))
  Receive input -> H.modify_ _ { input = input }
  ShowAccounts accounts -> H.modify_ _ { accounts = accounts }
  Describe description -> suggest (String.trim description)
  ChooseCategory code -> H.modify_ (chooseCategory (Id.fromText code))
  ChooseDirection code -> H.modify_ \state -> state
    { origin = Chosen -- a suggestion would undo it
    , direction = fromMaybe state.direction (Entries.directionOf code)
    }

-- | A salary comes in. Any other choice of the person stays as it is.
chooseCategory :: CategoryId -> State -> State
chooseCategory chosen state = state { origin = Chosen, category = Just chosen, direction = direction }
  where
  isIncome = Names.isOnlyIncome state.input.categories
  direction
    | isIncome (Just chosen) == isIncome state.category = state.direction
    | isIncome (Just chosen) = Income
    | otherwise = Expense

-- | Asks what an entry probably is. It only helps: a request that fails changes nothing,
-- | and the last description wins.
suggest :: String -> H.HalogenM State Action () Void AppM Unit
suggest description = do
  before <- H.get
  when (before.origin /= Chosen && before.description /= description) do
    H.modify_ _ { description = description }
    unless (description == "") do
      answer <- H.lift (Env.attempt (Categories.suggest description))
      case answer of
        Right (Just suggestion) -> H.modify_ (applySuggestion description suggestion)
        Right Nothing -> pure unit
        Left _ -> pure unit

-- | The person may have chosen while the services were thinking.
applySuggestion :: String -> Suggestion -> State -> State
applySuggestion description { category, direction } state
  | state.origin /= Chosen && state.description == description && Array.any ((_ == category) <<< _.id) (selectable state.input) =
      state { origin = Suggested, category = Just category, direction = direction }
  | otherwise = state

render :: forall widget. State -> HH.HTML widget Action
render state@{ input, accounts } = HH.div [ css "joined" ]
  ( [ Field.input (named Description)
        [ Field.limited descriptionLimit
        , Field.starting (maybe "" _.description input.initial)
        , HE.onValueChange Describe
        ]
    , Field.amount ((named Amount) { label = input.amountLabel }) (_.amount <$> input.initial)
    , Field.select (named Direction) (Entries.directionCode state.direction)
        [ HE.onValueChange ChooseDirection ]
        (map directionOption Entries.directions)
    , Field.select ((named Category) { note = suggestionNote state.origin })
        (maybe "" Id.toText state.category)
        [ HE.onValueChange ChooseCategory ]
        (map categoryOption (selectable input))
    , Field.account input.refused (fromMaybe [] (Remote.loaded accounts)) (_.account =<< input.initial)
    ]
      <> map HH.fromPlainHTML input.moment
      <>
        [ Field.input ((named Note) { isRequired = false })
            [ Field.limited noteLimit
            , HP.placeholder Words.tagHint
            , Field.starting (maybe "" _.note input.initial)
            ]
        ]
  )
  where
  named field = Field.named field input.refused
  directionOption direction =
    { value: Entries.directionCode direction, label: Names.direction direction }
  categoryOption category =
    { value: Id.toText category.id
    , label: Names.option category (Names.category input.categories category.id)
    }

suggestionNote :: Origin -> Maybe String
suggestionNote = case _ of
  Usual -> Nothing
  Suggested -> Just Words.suggested
  Chosen -> Nothing

-- | The most characters of a description.
descriptionLimit :: Int
descriptionLimit = 200

-- | The most characters of a note.
noteLimit :: Int
noteLimit = 1000
