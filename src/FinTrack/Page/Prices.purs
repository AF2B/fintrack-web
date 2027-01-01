-- | What the coupons tell about the prices of what a person buys.
module FinTrack.Page.Prices
  ( component
  ) where

import Prelude

import Control.Monad.Reader (ask)
import Data.Array as Array
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import FinTrack.Env (AppM, Env)
import FinTrack.Env as Env
import FinTrack.Part.Coupon.Read as ReadCoupon
import FinTrack.Part.Coupon.Record as RecordCoupon
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Coupons (Review)
import FinTrack.Server.Inflation (Basket, Change, Inflation)
import FinTrack.Server.Inflation as Inflation
import FinTrack.Server.Prices (Price, Prices, Product)
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Server.Remote as Remote
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Figures (Figure)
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

type Shown =
  { categories :: Remote (Array Category)
  , inflation :: Remote Inflation
  , prices :: Remote Prices
  }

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
  { initialState: \_ -> { shown: { categories: Loading, inflation: Loading, prices: Loading }, window: Nothing }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Follow }
  }

live :: Env -> Emitter Shown
live { queries } = ado
  categories <- Query.watch queries.categories unit
  inflation <- Inflation.liveInflation (Query.watch queries.officialInflation unit) (Query.watch queries.inflation)
  prices <- Query.watch queries.prices unit
  in { categories, inflation, prices }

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
render { shown: { categories, inflation, prices }, window } = Page.together
  [ Page.title Words.title [ Button.view (Button.secondary Coupons.title (Open Reading)) ]
  , Page.loaded Retry prices \{ products } ->
      if Array.null products then [ Page.empty Words.empty ]
      else
        [ Page.panel { title: Words.inflation, actions: [] }
            [ Page.loaded Retry inflation inflationParts ]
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

inflationParts :: forall widget action. Inflation -> Array (HH.HTML widget action)
inflationParts { count, needed, neededDays, basket, products } = case basket of
  Nothing -> [ Page.empty (Words.fewProducts { count, needed, days: neededDays }) ]
  Just known ->
    [ Figures.figures Words.inflation (basketFigures known)
    , HH.p [ css "inflation-note" ] [ HH.text (Words.explanation count <> " " <> officialNote known) ]
    ] <> heaviest (Array.filter (Cents.isPositive <<< _.increase) products)

basketFigures :: Basket -> Array Figure
basketFigures { before, now, change, official } =
  [ { label: Words.yourChange, value: Share.formatChange change }
  , { label: Words.officialChange, value: maybe Words.unknown (Share.formatChange <<< _.change) official }
  , { label: Words.before, value: Cents.format before }
  , { label: Words.now, value: Cents.format now }
  ]

officialNote :: Basket -> String
officialNote { official } = case official of
  Nothing -> Words.noOfficial
  Just { amount, until } -> Words.officialCost (Cents.format amount) (Calendar.formatMonth until)

-- | Who is to blame, when somebody is.
heaviest :: forall widget action. Array Change -> Array (HH.HTML widget action)
heaviest products
  | Array.null products = []
  | otherwise =
      [ HH.h3 [ css "inflation-heaviest" ] [ HH.text Words.heaviest ]
      , Table.stacked (\{ description, unit } -> description <> " " <> unit)
          [ Table.words Words.product \{ description } -> [ HH.text description ]
          , Table.number Words.first (priceOn <<< _.first)
          , Table.number Words.latest (priceOn <<< _.latest)
          , Table.number Words.change \{ change } -> [ HH.text (Share.formatChange change) ]
          , Table.number Words.weight \{ increase } -> [ HH.text ("+ " <> Cents.format increase) ]
          ]
          (Array.take heaviestShown products)
      ]

-- | As many as a person can act on.
heaviestShown :: Int
heaviestShown = 5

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
