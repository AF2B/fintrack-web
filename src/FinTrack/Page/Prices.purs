-- | What the coupons tell about the prices of what a person buys.
module FinTrack.Page.Prices
  ( component
  ) where

import Prelude

import Control.Monad.Reader (ask, asks)
import Data.Array as Array
import Data.Foldable (for_)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Effect.Class (liftEffect)
import FinTrack.Env (AppM, Env)
import FinTrack.Env as Env
import FinTrack.Page.Prices.Shopping as ShoppingPanel
import FinTrack.Part.Coupon.Read as ReadCoupon
import FinTrack.Part.Coupon.Record as RecordCoupon
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Coupons (Review)
import FinTrack.Server.Inflation (Basket, Change, Inflation)
import FinTrack.Server.Inflation as Inflation
import FinTrack.Server.Live as Live
import FinTrack.Server.Prices (Price, Prices, Product)
import FinTrack.Server.Query as Query
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Server.Remote as Remote
import FinTrack.Server.Session (Session)
import FinTrack.Server.Shared as Shared
import FinTrack.Server.Shopping (Item, Shopping, ShoppingList)
import FinTrack.ShoppingList as ShoppingList
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Figures (Figure)
import FinTrack.Ui.Figures as Figures
import FinTrack.Ui.Form as Form
import FinTrack.Ui.Html (css, detail, maybeHtml)
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Table as Table
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Share as Share
import FinTrack.Words.Coupons as Coupons
import FinTrack.Words.Prices as Words
import FinTrack.Words.Shopping as ShoppingWords
import Halogen as H
import Halogen.HTML as HH
import Halogen.Subscription (Emitter)

type Shown =
  { categories :: Remote (Array Category)
  , inflation :: Remote Inflation
  , prices :: Remote Prices
  , session :: Remote Session
  , list :: ShoppingList
  , shopping :: Remote Shopping
  }

type State = { shown :: Maybe Shown, window :: Maybe Window }

data Window
  = Reading
  | Recording Review
  | AddingItem (Maybe Product)
  | ChangingTripCost

data Action
  = Follow
  | Receive Shown
  | Retry
  | Open Window
  | Shut
  | RemoveItem Item
  | ClearList

type Slots =
  ( form :: Form.Slot Void String
  , readCoupon :: ReadCoupon.Slot
  , recordCoupon :: RecordCoupon.Slot
  )

type Html = H.ComponentHTML Action Slots AppM

component :: forall query. H.Component query Unit Void AppM
component = H.mkComponent
  { initialState: \_ -> { shown: Nothing, window: Nothing }
  , render: \{ shown, window } -> maybeHtml shown (render window)
  , eval: H.mkEval H.defaultEval { handleAction = handle, initialize = Just Follow }
  }

live :: Env -> Emitter Shown
live { queries, shoppingList } = ado
  categories <- Query.watch queries.categories unit
  inflation <- Inflation.liveInflation (Query.watch queries.officialInflation unit) (Query.watch queries.inflation)
  prices <- Query.watch queries.prices unit
  session <- Query.watch queries.session unit
  { list } <- Shared.watch shoppingList
  shopping <- Live.keepingLast $ Live.switch (Shared.watch shoppingList) \kept ->
    { subject: kept.person, remote: _ } <$>
      if Array.null kept.list.items then pure Loading
      else Query.watch queries.shopping kept.list
  in { categories, inflation, prices, session, list, shopping }

handle :: Action -> H.HalogenM State Action Slots Void AppM Unit
handle = case _ of
  Follow -> do
    env <- H.lift ask
    void (H.subscribe (Receive <$> live env))
  Receive shown -> do
    H.modify_ _ { shown = Just shown }
    for_ (Remote.loaded shown.session) \{ email } ->
      H.lift (asks _.shoppingList) >>= liftEffect <<< ShoppingList.open email
  Retry -> H.lift Env.retry
  Open window -> H.modify_ _ { window = Just window }
  Shut -> H.modify_ _ { window = Nothing }
  RemoveItem item -> changeList (ShoppingList.remove item)
  ClearList -> changeList _ { items = [] }

changeList :: (ShoppingList -> ShoppingList) -> H.HalogenM State Action Slots Void AppM Unit
changeList how = H.lift (asks _.shoppingList) >>= liftEffect <<< ShoppingList.change how

render :: Maybe Window -> Shown -> Html
render window shown@{ inflation, prices, list, shopping } = Page.together
  [ Page.title Words.title [ Button.view (Button.secondary Coupons.title (Open Reading)) ]
  , Page.loaded Retry prices \{ products } ->
      if Array.null products then [ Page.empty Words.empty ]
      else
        [ ShoppingPanel.panel shoppingActions list shopping
        , Page.panel { title: Words.inflation, actions: [] }
            [ Page.loaded Retry inflation inflationParts ]
        , Page.panel { title: Words.products, actions: [] } [ productTable products ]
        ]
  , maybeHtml window (viewWindow shown)
  ]

shoppingActions :: ShoppingPanel.Actions Action
shoppingActions =
  { add: Open (AddingItem Nothing)
  , remove: RemoveItem
  , clear: ClearList
  , changeTripCost: Open ChangingTripCost
  , retry: Retry
  }

viewWindow :: Shown -> Window -> Html
viewWindow { categories, prices, list } = case _ of
  Reading -> ReadCoupon.open case _ of
    ReadCoupon.Closed -> Shut
    ReadCoupon.Read review -> Open (Recording review)
  Recording review -> RecordCoupon.open
    { review, categories: fromMaybe [] (Remote.loaded categories) }
    (const Shut)
  AddingItem chosen -> Form.open "item"
    (ShoppingPanel.itemForm chosen (maybe [] _.products (Remote.loaded prices)))
    (const Shut)
  ChangingTripCost -> Form.open "trip-cost" (ShoppingPanel.tripCostForm list.tripCost) (const Shut)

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

productTable :: forall widget. Array Product -> HH.HTML widget Action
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
  , Table.actions \product ->
      [ Button.view
          (Button.quietAbout product.description ShoppingWords.addProduct (Open (AddingItem (Just product))))
      ]
  ]

priceOn :: forall widget action. Price -> Array (HH.HTML widget action)
priceOn { amount, date } =
  [ HH.text (Cents.format amount), detail [ HH.text (Calendar.formatDay date) ] ]
