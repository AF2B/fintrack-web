-- | The categories of a person, and what can be done to all the data at once.
module FinTrack.Page.Settings
  ( component
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import FinTrack.Env (AppM, Env)
import FinTrack.Env as Env
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Categories as Categories
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Failure (Failure(..))
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Server.Remote as Remote
import FinTrack.Server.Session (Session)
import FinTrack.Server.Session as Session
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Confirm (Question)
import FinTrack.Ui.Confirm as Confirm
import FinTrack.Ui.Download as Download
import FinTrack.Ui.Field as Field
import FinTrack.Ui.FileKinds as FileKinds
import FinTrack.Ui.Form (Form)
import FinTrack.Ui.Form as Form
import FinTrack.Ui.Html (css, maybeHtml, whenHtml)
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Table as Table
import FinTrack.Ui.Typed as Typed
import FinTrack.Ui.Upload as Upload
import FinTrack.Value.Id as Id
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Settings as Words
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Properties as HP
import Halogen.Subscription (Emitter)

type Shown = { categories :: Remote (Array Category), session :: Remote Session }

type State =
  { shown :: Shown
  , window :: Maybe Window
  , skipped :: Maybe Int -- ^ drafts that the last restored backup left out
  }

data Window
  = Adding
  | Restoring
  | Asking Question

data Action
  = Follow
  | Receive Shown
  | Retry
  | Open Window
  | Shut
  | FinishRestore Int

type Slots =
  ( download :: Download.Slot
  , form :: Form.Slot Void String
  , question :: Confirm.Slot Unit
  , upload :: Upload.Slot Int
  )

type Html = H.ComponentHTML Action Slots AppM

component :: forall query. H.Component query Unit Void AppM
component = H.mkComponent
  { initialState: \_ ->
      { shown: { categories: Loading, session: Loading }, window: Nothing, skipped: Nothing }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Follow }
  }

live :: Env -> Emitter Shown
live { queries } = ado
  categories <- Query.watch queries.categories unit
  session <- Query.watch queries.session unit
  in { categories, session }

handle :: Action -> H.HalogenM State Action Slots Void AppM Unit
handle = case _ of
  Follow -> do
    env <- H.lift ask
    void (H.subscribe (Receive <$> live env))
  Receive shown -> H.modify_ _ { shown = shown }
  Retry -> H.lift Env.retry
  Open window -> H.modify_ _ { window = Just window }
  Shut -> H.modify_ _ { window = Nothing }
  FinishRestore skipped -> H.modify_ _ { window = Nothing, skipped = Just skipped }

render :: State -> Html
render { shown: { categories, session }, window, skipped } = Page.together
  [ Page.title Words.title []
  , categoriesPanel categories
  , dataPanel (maybe false _.shared (Remote.loaded session)) skipped
  , maybeHtml window viewWindow
  ]

viewWindow :: Window -> Html
viewWindow = case _ of
  Adding -> Form.open "category" categoryForm (const Shut)
  Restoring -> Upload.window restoring case _ of
    Upload.Closed -> Shut
    Upload.Sent skipped -> FinishRestore skipped
  Asking question -> Confirm.ask question (const Shut)

categoriesPanel :: Remote (Array Category) -> Html
categoriesPanel categories = Page.panel
  { title: Words.categories
  , actions: [ Button.view (Button.secondary Words.addCategory (Open Adding)) ]
  }
  [ Page.loaded Retry categories \known ->
      [ categoryTable (Array.filter (not _.removed) known) ]
  ]

categoryTable :: Array Category -> Html
categoryTable = Table.scrolling (Id.toText <<< _.id)
  [ Table.text (Fields.label Label) \{ icon, label } -> [ HH.text (icon <> " " <> label) ]
  , Table.muted Words.origin \category ->
      [ HH.text (if Categories.isCustom category then Words.custom else Words.builtIn) ]
  , Table.actions \category ->
      [ whenHtml (Categories.isCustom category) \_ -> removeButton category ]
  ]

removeButton :: Category -> Html
removeButton { id, label } =
  Button.view (Button.quietAbout label Words.remove (Open (Asking question)))
  where
  question =
    { title: Words.removeCategoryTitle
    , text: Words.removeCategoryQuestion label
    , confirm: Words.remove
    , change: Env.send (Categories.remove id)
    }

categoryForm :: Form Void
categoryForm = Form.new Words.addCategory fields \_ typed ->
  pure (Env.send (Categories.create { label: Typed.text Label typed, icon: Typed.text Icon typed }))
  where
  fields :: Form.Fields
  fields refused =
    [ Field.text (Field.named Label refused) { initial: "", limit: labelLimit }
    , Field.input ((Field.named Icon refused) { isRequired = false })
        [ Field.limited iconLimit, HP.placeholder Words.iconHint ]
    ]

labelLimit :: Int
labelLimit = 40

iconLimit :: Int
iconLimit = 16

-- | What reaches every entry of a person, or of everyone who shares the data.
dataPanel :: Boolean -> Maybe Int -> Html
dataPanel isShared skipped = Page.panel { title: Words.dataTitle, actions: [] }
  [ whenHtml isShared \_ -> HH.p_ [ HH.text Words.familyNote ]
  , line Words.backupNote
      [ Download.button
          { label: Words.backup, path: Session.backupPath, name: Words.backupName }
      ]
  , line Words.restoreNote
      [ HH.output_ [ maybeHtml skipped (HH.text <<< Words.restored) ]
      , Button.view (Button.danger Words.restore (Open Restoring))
      ]
  , line Words.clearNote [ Button.view (Button.danger Words.clear (Open (Asking clearing))) ]
  ]
  where
  line note controls = HH.div [ css "data-line" ] ([ HH.p_ [ HH.text note ] ] <> controls)

restoring :: Upload.Upload Int
restoring =
  { title: Words.restore
  , note: Words.restoreNote
  , files:
      { accept: FileKinds.backup
      , isMultiple: false
      , confirm: Words.restoreConfirm
      , send: restoreFirst
      }
  }
  where
  restoreFirst files =
    maybe (pure (Left ChangedFile)) (Env.send <<< Session.restore) (Array.head files)

clearing :: Question
clearing =
  { title: Words.clear
  , text: Words.clearQuestion
  , confirm: Words.clearConfirm
  , change: Env.send Entries.clear
  }
