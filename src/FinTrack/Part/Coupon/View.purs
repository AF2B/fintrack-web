-- | Shows what was bought with an entry.
module FinTrack.Part.Coupon.View
  ( Input
  , Output(..)
  , Slot
  , open
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Maybe (Maybe(..))
import FinTrack.Env (AppM)
import FinTrack.Env as Env
import FinTrack.Part.Coupon.Items as Items
import FinTrack.Server.Coupons (Coupon)
import FinTrack.Server.Coupons as Coupons
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Confirm as Confirm
import FinTrack.Ui.Dialog as Dialog
import FinTrack.Ui.Html (css, whenHtml)
import FinTrack.Ui.Page as Page
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (EntryId)
import FinTrack.Words.Coupons as Words
import FinTrack.Words.Forms as Forms
import Halogen as H
import Halogen.HTML as HH
import Type.Proxy (Proxy(..))

type Input =
  { entry :: EntryId
  , closed :: Boolean -- ^ what is in a closed month cannot be removed
  }

data Output = Closed

type Slot = forall query. H.Slot query Output Unit

type State = { input :: Input, coupon :: Remote Coupon, isAsking :: Boolean }

data Action
  = Open
  | Receive (Remote Coupon)
  | Retry
  | Ask
  | Answer Confirm.Output
  | Leave

type Slots = (question :: Confirm.Slot Unit)

open
  :: forall action slots
   . Input
  -> (Output -> action)
  -> H.ComponentHTML action (viewCoupon :: Slot | slots) AppM
open = HH.slot (Proxy @"viewCoupon") unit component

component :: forall query. H.Component query Input Output AppM
component = H.mkComponent
  { initialState: \input -> { input, coupon: Loading, isAsking: false }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Open }
  }

handle :: Action -> H.HalogenM State Action Slots Output AppM Unit
handle = case _ of
  Open -> do
    Dialog.open
    { queries } <- H.lift ask
    { input: { entry } } <- H.get
    void (H.subscribe (Receive <$> Query.watch queries.coupon entry))
  Receive coupon -> H.modify_ _ { coupon = coupon }
  Retry -> H.lift Env.retry
  Ask -> H.modify_ _ { isAsking = true }
  Answer Confirm.Closed -> H.modify_ _ { isAsking = false }
  Answer Confirm.Confirmed -> handle Leave
  Leave -> Dialog.close *> H.raise Closed

render :: State -> H.ComponentHTML Action Slots AppM
render { input: { entry, closed }, coupon, isAsking } = Dialog.view
  { title: Words.title, size: Dialog.Wide, leave: Leave }
  [ Page.loaded Retry coupon \{ store, date, total, items } ->
      [ HH.p [ css "coupon-summary" ]
          [ HH.text store
          , HH.span_ [ HH.text (Words.summary (Calendar.formatDay date) (Cents.format total)) ]
          ]
      , Items.table items
      ]
  , HH.div [ css "buttons" ]
      [ whenHtml (not closed) \_ -> Button.view (Button.quiet Words.remove Ask)
      , Button.view (Button.secondary Forms.close Leave)
      ]
  , whenHtml isAsking \_ -> Confirm.ask question Answer
  ]
  where
  question =
    { title: Words.remove
    , text: Words.removeQuestion
    , confirm: Words.remove
    , change: Env.send (Coupons.remove entry)
    }
