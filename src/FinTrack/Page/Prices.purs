-- | What the coupons tell about the prices of what a person buys.
module FinTrack.Page.Prices
  ( component
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Array as Array
import Data.Maybe (Maybe(..), fromMaybe)
import FinTrack.Env (AppM, Env)
import FinTrack.Env as Env
import FinTrack.Part.Coupon.Read as ReadCoupon
import FinTrack.Part.Coupon.Record as RecordCoupon
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Coupons (Review)
import FinTrack.Server.Prices (Basket, Price, Prices, Product)
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Server.Remote as Remote
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Figures as Figures
import FinTrack.Ui.Html (css, detail, maybeHtml)
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Table as Table
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Share as Share
import FinTrack.Words.Coupons as Coupons
import FinTrack.Words.Prices as Words
import Halogen as H
import Halogen.HTML as HH
import Halogen.Subscription (Emitter)

type Shown = { categories :: Remote (Array Category), prices :: Remote Prices }

type State = { shown :: Shown, window :: Maybe Window }

data Window
  = Reading
  | Recording Review

data Action
  = Follow
  | Receive Shown
  | Retry
  | Open Window
  | Shut

type Slots = (readCoupon :: ReadCoupon.Slot, recordCoupon :: RecordCoupon.Slot)

type Html = H.ComponentHTML Action Slots AppM

component :: forall query. H.Component query Unit Void AppM
component = H.mkComponent
  { initialState: \_ -> { shown: { categories: Loading, prices: Loading }, window: Nothing }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Follow }
  }

live :: Env -> Emitter Shown
live { queries } = ado
  categories <- Query.watch queries.categories unit
  prices <- Query.watch queries.prices unit
  in { categories, prices }

handle :: Action -> H.HalogenM State Action Slots Void AppM Unit
handle = case _ of
  Follow -> do
    env <- H.lift ask
    void (H.subscribe (Receive <$> live env))
  Receive shown -> H.modify_ _ { shown = shown }
  Retry -> H.lift Env.retry
  Open window -> H.modify_ _ { window = Just window }
  Shut -> H.modify_ _ { window = Nothing }

render :: State -> Html
render { shown: { categories, prices }, window } = Page.together
  [ Page.title Words.title [ Button.view (Button.secondary Coupons.title (Open Reading)) ]
  , Page.loaded Retry prices \{ basket, products } ->
      if Array.null products then [ Page.empty Words.empty ]
      else
        [ basketPanel basket
        , Page.panel { title: Words.products, actions: [] } [ productTable products ]
        ]
  , maybeHtml window (viewWindow (fromMaybe [] (Remote.loaded categories)))
  ]

viewWindow :: Array Category -> Window -> Html
viewWindow categories = case _ of
  Reading -> ReadCoupon.open case _ of
    ReadCoupon.Closed -> Shut
    ReadCoupon.Read review -> Open (Recording review)
  Recording review -> RecordCoupon.open { review, categories } (const Shut)

basketPanel :: forall widget action. Basket -> HH.HTML widget action
basketPanel { count, before, now, change }
  | count == 0 = Page.empty Words.noBasket
  | otherwise = Page.panel { title: Words.basket, actions: [] }
      [ Figures.figures Words.basket
          [ { label: Words.change, value: Share.formatChange change }
          , { label: Words.before, value: Cents.format before }
          , { label: Words.now, value: Cents.format now }
          ]
      , HH.p_ [ HH.text (Words.explanation count) ]
      ]

productTable :: forall widget action. Array Product -> HH.HTML widget action
productTable = Table.stacked (\{ description, unit } -> description <> " " <> unit)
  [ Table.words Words.product \{ description, unit } ->
      [ HH.text (description <> " "), HH.span [ css "table-muted" ] [ HH.text unit ] ]
  , Table.number Words.times \{ days } -> [ HH.text (show days) ]
  , Table.number Words.first (priceOn <<< _.first)
  , Table.number Words.latest (priceOn <<< _.latest)
  , Table.number Words.change \{ change } -> [ HH.text (Share.formatChange change) ]
  , Table.words Words.cheapest \{ cheapest } ->
      [ HH.span_ [ HH.text cheapest.store ]
      , detail [ HH.text (Cents.format cheapest.amount) ]
      ]
  ]

priceOn :: forall widget action. Price -> Array (HH.HTML widget action)
priceOn { amount, date } =
  [ HH.text (Cents.format amount), detail [ HH.text (Calendar.formatDay date) ] ]
