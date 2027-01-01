-- | How the prices of what a person buys change, from the fiscal coupons.
module FinTrack.Server.Prices
  ( Basket
  , Price
  , Prices
  , Product
  , priceCodec
  , prices
  , pricesCodec
  ) where

import Prelude

import Data.Codec ((~))
import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import FinTrack.Server.Codec (required)
import FinTrack.Server.Http (Request)
import FinTrack.Server.Http as Http
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Share (Share)
import FinTrack.Value.Share as Share

type Price = { amount :: Cents, store :: String, date :: Day }

type Product =
  { description :: String
  , unit :: String
  , days :: Int -- ^ on how many days it was bought
  , first :: Price
  , latest :: Price
  , cheapest :: Price
  , change :: Share
  }

-- | The products that were bought more than once, at the first and at the last price.
type Basket = { count :: Int, before :: Cents, now :: Cents, change :: Share }

type Prices = { basket :: Basket, products :: Array Product }

prices :: Request Prices
prices = Http.get "/transactions/prices" pricesCodec

pricesCodec :: JsonCodec Prices
pricesCodec = Codec.object "Prices" ado
  basket <- _.basket ~ required "basket" basketCodec
  products <- _.products ~ required "products" (Codec.array productCodec)
  in { basket, products }

basketCodec :: JsonCodec Basket
basketCodec = Codec.object "Basket" ado
  count <- _.count ~ required "count" Codec.int
  before <- _.before ~ required "before_cents" Cents.codec
  now <- _.now ~ required "now_cents" Cents.codec
  change <- _.change ~ required "change_bp" Share.codec
  in { count, before, now, change }

productCodec :: JsonCodec Product
productCodec = Codec.object "Product" ado
  description <- _.description ~ required "description" Codec.string
  unit <- _.unit ~ required "unit" Codec.string
  days <- _.days ~ required "days" Codec.int
  first <- _.first ~ required "first" priceCodec
  latest <- _.latest ~ required "latest" priceCodec
  cheapest <- _.cheapest ~ required "cheapest" priceCodec
  change <- _.change ~ required "change_bp" Share.codec
  in { description, unit, days, first, latest, cheapest, change }

priceCodec :: JsonCodec Price
priceCodec = Codec.object "Price" ado
  amount <- _.amount ~ required "amount_cents" Cents.codec
  store <- _.store ~ required "store" Codec.string
  date <- _.date ~ required "date" Calendar.dayCodec
  in { amount, store, date }
