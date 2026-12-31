-- | Where the money is, what each card charges, and the money that changed place.
module FinTrack.Page.Accounts
  ( component
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Array as Array
import Data.Maybe (Maybe(..), isJust)
import Effect.Class (liftEffect)
import FinTrack.Env (AppM, Env)
import FinTrack.Env as Env
import FinTrack.Page.Accounts.Forms (TransferOrigin(..))
import FinTrack.Page.Accounts.Forms as AccountForms
import FinTrack.Page.Accounts.Statements as Statements
import FinTrack.Server.Accounts (Account, Transfer)
import FinTrack.Server.Accounts as Accounts
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote)
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Confirm (Question)
import FinTrack.Ui.Confirm as Confirm
import FinTrack.Ui.Form as Form
import FinTrack.Ui.Html (detail, maybeHtml, whenHtml)
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Table as Table
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id as Id
import FinTrack.Words.Accounts as Words
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Forms as Forms
import Halogen as H
import Halogen.HTML as HH
import Halogen.Subscription (Emitter)

type Shown = { accounts :: Remote (Array Account), transfers :: Remote (Array Transfer) }

type State = { shown :: Maybe Shown, window :: Maybe Window }

data Window
  = Changing (Maybe Account) -- ^ nothing for a new one
  | Transferring Day TransferOrigin
  | Asking Question

data Action
  = Follow
  | Receive Shown
  | Retry
  | Open Window
  | StartTransfer TransferOrigin
  | Shut

type Slots =
  ( form :: Form.Slot Void String
  , question :: Confirm.Slot Unit
  , statements :: Statements.Slot
  )

type Html = H.ComponentHTML Action Slots AppM

component :: forall query. H.Component query Unit Void AppM
component = H.mkComponent
  { initialState: \_ -> { shown: Nothing, window: Nothing }
  , render: \{ shown, window } -> maybeHtml shown (render window)
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Follow }
  }

live :: Env -> Emitter Shown
live { queries } = ado
  accounts <- Query.watch queries.accounts unit
  transfers <- Query.watch queries.transfers unit
  in { accounts, transfers }

handle :: Action -> H.HalogenM State Action Slots Void AppM Unit
handle = case _ of
  Follow -> do
    env <- H.lift ask
    void (H.subscribe (Receive <$> live env))
  Receive shown -> H.modify_ _ { shown = Just shown }
  Retry -> H.lift Env.retry
  Open window -> H.modify_ _ { window = Just window }
  StartTransfer origin -> do
    today <- liftEffect Calendar.today
    H.modify_ _ { window = Just (Transferring today origin) }
  Shut -> H.modify_ _ { window = Nothing }

render :: Maybe Window -> Shown -> Html
render window { accounts, transfers } = Page.loaded Retry accounts \every ->
  let
    inUse = Array.filter (not _.removed) every
    canTransfer = Array.length inUse >= AccountForms.fewestAccounts
  in
    [ Page.title Words.title
        [ whenHtml canTransfer \_ ->
            Button.view (Button.secondary Words.transfer (StartTransfer Usual))
        , Button.view (Button.primary Words.add (Open (Changing Nothing)))
        ]
    , accountsPanel inUse
    , Page.together (map (statementsOf canTransfer) (Array.filter (isJust <<< _.card) inUse))
    , transfersPanel every transfers
    , maybeHtml window (viewWindow every)
    ]

statementsOf :: Boolean -> Account -> Html
statementsOf canPay card = Statements.panel { card, canPay } \(Statements.Pay amount) ->
  StartTransfer (Paying { card: card.id, amount })

viewWindow :: Array Account -> Window -> Html
viewWindow accounts = case _ of
  Changing existing -> Form.open "account" (AccountForms.account existing) (const Shut)
  Transferring today origin -> Form.open "transfer"
    (AccountForms.transfer (Array.filter (isAvailable origin) accounts) today origin)
    (const Shut)
  Asking question -> Confirm.ask question (const Shut)

-- | A removed account stays in the transfers that it already has.
isAvailable :: TransferOrigin -> Account -> Boolean
isAvailable origin { id, removed } = not removed || case origin of
  Usual -> false
  Paying _ -> false
  Correcting { from, to } -> id == from || id == to

accountsPanel :: Array Account -> Html
accountsPanel accounts = Page.panel { title: Words.accounts, actions: [] }
  if Array.null accounts then [ Page.empty Words.empty ]
  else [ HH.p_ [ HH.text Words.note ], accountTable accounts ]

accountTable :: Array Account -> Html
accountTable = Table.stacked (Id.toText <<< _.id)
  [ Table.heading (Fields.label Name) \{ name, card } ->
      [ HH.text name
      , maybeHtml card \{ closingDay, dueDay } ->
          detail [ HH.text (Words.cardDays closingDay dueDay) ]
      ]
  , Table.number Words.balance \{ balance } -> [ HH.text (Cents.format balance) ]
  , Table.number Words.initial \{ initial } -> [ HH.text (Cents.format initial) ]
  , Table.actions accountActions
  ]

accountActions :: Account -> Array Html
accountActions account@{ id, name } =
  [ Button.view (Button.quietAbout name Forms.edit (Open (Changing (Just account))))
  , Button.view (Button.quietAbout name Forms.delete (Open (Asking question)))
  ]
  where
  question =
    { title: Words.deleteTitle
    , text: Words.deleteQuestion name
    , confirm: Forms.delete
    , change: Env.send (Accounts.remove id)
    }

transfersPanel :: Array Account -> Remote (Array Transfer) -> Html
transfersPanel accounts transfers = Page.panel { title: Words.transfers, actions: [] }
  [ Page.loaded Retry transfers \known ->
      [ if Array.null known then Page.empty Words.noTransfers else transferTable accounts known ]
  ]

transferTable :: Array Account -> Array Transfer -> Html
transferTable accounts = Table.stacked (Id.toText <<< _.id)
  [ Table.date (Fields.label Date) \{ date } -> [ HH.text (Calendar.formatDay date) ]
  , Table.words (Fields.label From) \{ from, note } ->
      [ HH.text (nameOf from), whenHtml (note /= "") \_ -> detail [ HH.text note ] ]
  , Table.text (Fields.label To) \{ to } -> [ HH.text (nameOf to) ]
  , Table.number (Fields.label Amount) \{ amount } -> [ HH.text (Cents.format amount) ]
  , Table.actions actions
  ]
  where
  nameOf = Names.account accounts
  actions transfer@{ id, from, to, date } =
    [ Button.view (Button.quietAbout route Forms.edit (StartTransfer (Correcting transfer)))
    , Button.view (Button.quietAbout route Forms.delete (Open (Asking question)))
    ]
    where
    route = Words.route (nameOf from) (nameOf to) <> ", " <> Calendar.formatDay date
    question =
      { title: Words.deleteTransferTitle
      , text: Words.deleteTransferQuestion (nameOf from) (nameOf to)
      , confirm: Forms.delete
      , change: Env.send (Accounts.removeTransfer id)
      }
