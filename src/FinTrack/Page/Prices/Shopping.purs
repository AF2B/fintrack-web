-- | The shopping list, and where it costs less.
module FinTrack.Page.Prices.Shopping
  ( Actions
  , itemForm
  , panel
  , tripCostForm
  ) where

import Prelude

import Control.Monad.Reader (asks)
import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import Data.Tuple (Tuple(..))
import Effect.Class (liftEffect)
import FinTrack.Env (AppM)
import FinTrack.Server.Failure (Failure)
import FinTrack.Server.Prices (Product)
import FinTrack.Server.Remote (Remote)
import FinTrack.Server.Shopping (Item, Line, Plan, Shopping, ShoppingList)
import FinTrack.ShoppingList as ShoppingList
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Field as Field
import FinTrack.Ui.Form (Form)
import FinTrack.Ui.Form as Form
import FinTrack.Ui.Html (css, detail, maybeHtml, whenHtml)
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Table as Table
import FinTrack.Ui.Typed as Typed
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Quantity as Quantity
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Shopping as Words
import Halogen.HTML as HH
import Halogen.HTML.Elements.Keyed as HK

-- | What a person does with the list.
type Actions action =
  { add :: action
  , remove :: Item -> action
  , clear :: action
  , changeTripCost :: action
  , retry :: action
  }

panel
  :: forall widget action
   . Actions action
  -> ShoppingList
  -> Remote Shopping
  -> HH.HTML widget action
panel actions list remote = Page.panel { title: Words.title, actions: buttons }
  if isEmpty then [ HH.p [ css "explanation" ] [ HH.text Words.explanation ] ]
  else
    [ HK.ul [ css "changes" ] (map (itemLine actions.remove) list.items)
    , HH.div [ css "result-note" ]
        [ HH.text (Words.tripCost (Cents.format list.tripCost) <> " ")
        , Button.view (Button.quiet Words.changeTripCost actions.changeTripCost)
        ]
    , Page.loaded actions.retry remote answer
    ]
  where
  isEmpty = Array.null list.items
  buttons =
    (if isEmpty then [] else [ Button.view (Button.quiet Words.clear actions.clear) ])
      <> [ Button.view ((Button.secondary Words.add actions.add) { isDisabled = ShoppingList.isFull list }) ]

itemLine :: forall widget action. (Item -> action) -> Item -> Tuple String (HH.HTML widget action)
itemLine remove item = Tuple (nameOf item) $ HH.li_
  [ HH.strong_ [ HH.text item.description ]
  , HH.span [ css "change-effect" ] [ HH.text (amountOf item) ]
  , Button.view (Button.quietAbout item.description Words.remove (remove item))
  ]

answer :: forall widget action. Shopping -> Array (HH.HTML widget action)
answer { plans, unknown } =
  [ maybeHtml (Array.head plans) bestPlan
  , maybeHtml (Array.index plans 1) \{ stores, total } ->
      note (Words.otherPlan stores (Cents.format total))
  , whenHtml (not (Array.null unknown)) \_ -> note (Words.unknown (map _.description unknown))
  ]

bestPlan :: forall widget action. Plan -> HH.HTML widget action
bestPlan { stores, lines, missing, goods, trips, total } = HH.div [ css "joined" ]
  [ HH.p [ css "shopping-best" ] [ HH.text (Words.bestPlan stores (Cents.format total)) ]
  , note (Words.total (Cents.format goods) (Cents.format trips) (Array.length stores))
  , lineTable lines
  , whenHtml (not (Array.null missing)) \_ -> note (Words.missing (map _.description missing))
  ]

note :: forall widget action. String -> HH.HTML widget action
note text = HH.p [ css "inflation-note" ] [ HH.text text ]

lineTable :: forall widget action. Array Line -> HH.HTML widget action
lineTable = Table.stacked nameOf
  [ Table.words (Fields.label Product) \line ->
      [ HH.text line.description, detail [ HH.text (amountOf line) ] ]
  , Table.words Words.store \{ price } -> [ HH.text price.store ]
  , Table.number (Fields.label Amount) \{ price } ->
      [ HH.text (Cents.format price.amount), detail [ HH.text (Calendar.formatDay price.date) ] ]
  , Table.number Words.cost \{ cost } -> [ HH.text (Cents.format cost) ]
  ]

-- | How much of an item, such as `2 UN`.
amountOf :: forall rest. { quantity :: Quantity.Quantity, unit :: String | rest } -> String
amountOf { quantity, unit } = Quantity.format quantity <> " " <> unit

nameOf :: forall rest. { description :: String, unit :: String | rest } -> String
nameOf { description, unit } = description <> " · " <> unit

-- | Chooses one of the products that have a price, and how much of it.
itemForm :: Maybe Product -> Array Product -> Form Void
itemForm chosen products = (Form.new Words.add fields send) { confirm = Words.add }
  where
  fields :: Form.Fields
  fields refused =
    [ Field.choice (Field.named Product refused) (maybe "" nameOf chosen) (map option products)
    , Field.input (Field.named Quantity refused) [ Field.starting "1", Field.limited quantityLimit ]
    ]
  option known = { value: nameOf known, label: nameOf known }
  quantityLimit = 11
  send _ typed = ado
    { description, unit } <- Typed.choice products nameOf Product typed
    quantity <- Typed.quantity Quantity typed
    in change (ShoppingList.add { description, unit, quantity })

tripCostForm :: Cents -> Form Void
tripCostForm cost = Form.new Words.changeTripCost fields send
  where
  fields :: Form.Fields
  fields refused =
    [ Field.amount ((Field.named TripCost refused) { isRequired = false, note = Just Words.tripCostNote }) (Just cost) ]
  send _ typed = (\amount -> change _ { tripCost = amount }) <$> Typed.amountOrZero TripCost typed

change :: (ShoppingList -> ShoppingList) -> AppM (Either Failure Unit)
change how = asks _.shoppingList >>= liftEffect <<< ShoppingList.change how >>= pure <<< Right
