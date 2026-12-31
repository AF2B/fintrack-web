-- | The statements of a credit card, and the entries of each one.
module FinTrack.Page.Accounts.Statements
  ( Input
  , Output(..)
  , Slot
  , panel
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Array as Array
import Data.Maybe (Maybe(..), maybe)
import FinTrack.Env (AppM)
import FinTrack.Env as Env
import FinTrack.Page.Accounts.StatementEntries as StatementEntries
import FinTrack.Server.Accounts (Account, Statement)
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Html (detail, maybeHtml, whenHtml)
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Table as Table
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id as Id
import FinTrack.Words.Accounts as Words
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import Halogen as H
import Halogen.HTML as HH
import Type.Proxy (Proxy(..))

type Input =
  { card :: Account
  , canPay :: Boolean -- ^ whether there is another account
  }

data Output = Pay Cents

type Slot = forall query. H.Slot query Output String

type State =
  { input :: Input, statements :: Remote (Array Statement), opened :: Maybe Statement }

data Action
  = Follow
  | ReceiveInput Input
  | Receive (Remote (Array Statement))
  | Retry
  | Open Statement
  | Shut
  | StartPayment Cents

type Slots = (statementEntries :: StatementEntries.Slot)

type Html = H.ComponentHTML Action Slots AppM

panel
  :: forall action slots
   . Input
  -> (Output -> action)
  -> H.ComponentHTML action (statements :: Slot | slots) AppM
panel input = HH.slot (Proxy @"statements") (Id.toText input.card.id) component input

component :: forall query. H.Component query Input Output AppM
component = H.mkComponent
  { initialState: \input -> { input, statements: Loading, opened: Nothing }
  , render
  , eval: H.mkEval H.defaultEval
      { handleAction = handle, initialize = Just Follow, receive = Just <<< ReceiveInput }
  }

handle :: Action -> H.HalogenM State Action Slots Output AppM Unit
handle = case _ of
  Follow -> do
    { queries } <- H.lift ask
    { input: { card } } <- H.get
    void (H.subscribe (Receive <$> Query.watch queries.statements card.id))
  ReceiveInput input -> H.modify_ _ { input = input }
  Receive statements -> H.modify_ _ { statements = statements }
  Retry -> H.lift Env.retry
  Open statement -> H.modify_ _ { opened = Just statement }
  Shut -> H.modify_ _ { opened = Nothing }
  StartPayment amount -> H.raise (Pay amount)

render :: State -> Html
render { input: { card, canPay }, statements, opened } =
  Page.panel { title: Words.statementsOf card.name, actions: [] }
    [ HH.p_ [ HH.text Words.statementNote ]
    , Page.loaded Retry statements \known -> [ table canPay known ]
    , maybeHtml opened \{ closesOn, dueOn } ->
        StatementEntries.open { card: card.id, closesOn, dueOn } (const Shut)
    ]

type Line = { statement :: Statement, state :: String }

table :: Boolean -> Array Statement -> Html
table canPay statements = Table.stacked (Calendar.dayText <<< _.statement.closesOn)
  [ (Table.labelled (Table.date Words.dueOn \{ statement } -> [ HH.text (Calendar.formatDay statement.dueOn) ]))
      { isHeading = true }
  , Table.number (Fields.label Amount) \{ statement } -> [ HH.text (Cents.format statement.amount) ]
  , Table.date Words.closesOn \{ statement } -> [ HH.text (Calendar.formatDay statement.closesOn) ]
  , Table.muted Words.state situation
  , Table.actions (actionsOf canPay <<< _.statement)
  ]
  (Array.mapWithIndex line statements)
  where
  line index statement =
    { statement, state: stateOf (Array.index statements (index - 1)) statement }

-- | What happens to a statement, given the one before it.
stateOf :: Maybe Statement -> Statement -> String
stateOf previous { closed, amount, remaining, scheduled }
  | closed && (not (Cents.isPositive amount) || Cents.isPositive remaining) = Words.closed
  | closed && Cents.isPositive scheduled = Words.scheduled
  | closed = Words.paid
  -- The open statement comes right after the last closed one.
  | maybe true _.closed previous = Words.open
  | otherwise = Words.next

situation :: Line -> Array Html
situation { statement: { amount, remaining, scheduled, carried }, state } =
  [ HH.text state
  , part (owes && remaining < amount) (Words.remaining (Cents.format remaining))
  , part (owes && Cents.isPositive scheduled) (Words.scheduledPart (Cents.format scheduled))
  , part (Cents.isPositive carried) (Words.carried (Cents.format carried))
  ]
  where
  owes = Cents.isPositive remaining
  part isShown words = whenHtml isShown \_ -> detail [ HH.text words ]

actionsOf :: Boolean -> Statement -> Array Html
actionsOf canPay statement@{ dueOn, count, payable } =
  [ whenHtml (count > 0) \_ -> Button.view
      ((Button.quiet Words.entries (Open statement)) { accessible = Words.entriesOf dueDay })
  , whenHtml (canPay && Cents.isPositive payable) \_ -> Button.view
      ((Button.quiet Words.pay (StartPayment payable)) { accessible = Words.payOf dueDay })
  ]
  where
  dueDay = Calendar.formatDay dueOn
