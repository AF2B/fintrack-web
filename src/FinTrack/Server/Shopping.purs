-- | Where a shopping list costs less, by what the person paid in each store.
module FinTrack.Server.Shopping
  ( Item
  , Line
  , Plan
  , Shopping
  , ShoppingList
  , listCodec
  , plan
  , shoppingCodec
  ) where

import Prelude

import Data.Codec ((~))
import Data.Codec.Argonaut (JPropCodec, JsonCodec)
import Data.Codec.Argonaut as Codec
import FinTrack.Server.Codec (required)
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import FinTrack.Server.Prices (Price, priceCodec)
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Quantity (Quantity)
import FinTrack.Value.Quantity as Quantity

-- | Something to buy.
type Item = { description :: String, unit :: String, quantity :: Quantity }

type ShoppingList =
  { items :: Array Item
  , tripCost :: Cents -- ^ of going to each store
  }

-- | An item in the store where it costs less.
type Line =
  { description :: String
  , unit :: String
  , quantity :: Quantity
  , price :: Price
  , cost :: Cents
  }

type Plan =
  { stores :: Array String
  , lines :: Array Line
  , missing :: Array Item -- ^ what only other stores had
  , goods :: Cents
  , trips :: Cents
  , total :: Cents
  }

type Shopping =
  { plans :: Array Plan -- ^ the best one first
  , unknown :: Array Item -- ^ what has no price in any store
  }

-- | Compares the stores. It records nothing.
plan :: ShoppingList -> Request Shopping
plan list = Http.ask Post "/transactions/shopping" (Http.jsonBody (Codec.encode listCodec list)) shoppingCodec

listCodec :: JsonCodec ShoppingList
listCodec = Codec.object "ShoppingList" ado
  items <- _.items ~ required "items" (Codec.array itemCodec)
  tripCost <- _.tripCost ~ required "trip_cost_cents" Cents.codec
  in { items, tripCost }

shoppingCodec :: JsonCodec Shopping
shoppingCodec = Codec.object "Shopping" ado
  plans <- _.plans ~ required "plans" (Codec.array planCodec)
  unknown <- _.unknown ~ required "unknown" (Codec.array itemCodec)
  in { plans, unknown }

planCodec :: JsonCodec Plan
planCodec = Codec.object "Plan" ado
  stores <- _.stores ~ required "stores" (Codec.array Codec.string)
  lines <- _.lines ~ required "lines" (Codec.array lineCodec)
  missing <- _.missing ~ required "missing" (Codec.array itemCodec)
  goods <- _.goods ~ required "goods_cents" Cents.codec
  trips <- _.trips ~ required "trips_cents" Cents.codec
  total <- _.total ~ required "total_cents" Cents.codec
  in { stores, lines, missing, goods, trips, total }

itemCodec :: JsonCodec Item
itemCodec = Codec.object "Item" itemProps

lineCodec :: JsonCodec Line
lineCodec = Codec.object "Line" ado
  { description, unit, quantity } <- itemOf ~ itemProps
  price <- _.price ~ required "price" priceCodec
  cost <- _.cost ~ required "cost_cents" Cents.codec
  in { description, unit, quantity, price, cost }
  where
  itemOf { description, unit, quantity } = { description, unit, quantity }

itemProps :: JPropCodec Item
itemProps = ado
  description <- _.description ~ required "description" Codec.string
  unit <- _.unit ~ required "unit" Codec.string
  quantity <- _.quantity ~ required "quantity_e4" Quantity.codec
  in { description, unit, quantity }
