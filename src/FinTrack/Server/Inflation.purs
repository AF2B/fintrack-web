-- | How much more a person pays for what they buy again, beside the official index.
module FinTrack.Server.Inflation
  ( Basket
  , Change
  , Inflation
  , MonthlyChange
  , Official
  , inflation
  , inflationCodec
  , liveInflation
  , official
  , officialCodec
  ) where

import Prelude

import Data.Codec ((~))
import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Maybe (Maybe)
import Data.Profunctor (dimap)
import FinTrack.Server.Codec (optional, required)
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import FinTrack.Server.Live as Live
import FinTrack.Server.Prices (Price, priceCodec)
import FinTrack.Server.Remote (Remote(..))
import FinTrack.Value.Calendar (Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Share (Share)
import FinTrack.Value.Share as Share
import Halogen.Subscription (Emitter)

-- | How much the official index changed in a month.
type MonthlyChange = { month :: Month, change :: Share }

-- | What the basket would cost if its prices had followed the official index.
type Official = { amount :: Cents, change :: Share, until :: Month }

-- | The same purchase, at the first prices and at the latest ones.
type Basket = { before :: Cents, now :: Cents, change :: Share, official :: Maybe Official }

type Change =
  { description :: String
  , unit :: String
  , first :: Price
  , latest :: Price
  , increase :: Cents -- ^ how much it weighs on the basket
  , change :: Share
  }

type Inflation =
  { count :: Int -- ^ how many products can be compared
  , needed :: Int
  , neededDays :: Int
  , basket :: Maybe Basket -- ^ nothing while the products are too few
  , products :: Array Change -- ^ the ones that weigh the most come first
  }

-- | The official index of the last months.
official :: Request (Array MonthlyChange)
official = Http.get "/coupons/official-inflation" officialCodec

-- | Compares what the person paid with an index. It records nothing.
inflation :: Array MonthlyChange -> Request Inflation
inflation index =
  Http.ask Post "/transactions/inflation" (Http.jsonBody (Codec.encode indexCodec index)) inflationCodec

-- | The inflation beside the official index. Without the index, a person still sees theirs.
liveInflation
  :: Emitter (Remote (Array MonthlyChange))
  -> (Array MonthlyChange -> Emitter (Remote Inflation))
  -> Emitter (Remote Inflation)
liveInflation index measured = Live.switch index case _ of
  Loading -> pure Loading
  Failed _ -> measured []
  Loaded known _ -> measured known

officialCodec :: JsonCodec (Array MonthlyChange)
officialCodec = Codec.array $ Codec.object "MonthlyChange" ado
  month <- _.month ~ required "month" Calendar.monthCodec
  change <- _.change ~ required "change_bp" Share.codec
  in { month, change }

indexCodec :: JsonCodec (Array MonthlyChange)
indexCodec = dimap { index: _ } _.index $ Codec.object "Index" ado
  index <- _.index ~ required "index" officialCodec
  in { index }

inflationCodec :: JsonCodec Inflation
inflationCodec = Codec.object "Inflation" ado
  count <- _.count ~ required "count" Codec.int
  needed <- _.needed ~ required "needed" Codec.int
  neededDays <- _.neededDays ~ required "needed_days" Codec.int
  basket <- _.basket ~ optional "basket" basketCodec
  products <- _.products ~ required "products" (Codec.array changeCodec)
  in { count, needed, neededDays, basket, products }

basketCodec :: JsonCodec Basket
basketCodec = Codec.object "Basket" ado
  before <- _.before ~ required "before_cents" Cents.codec
  now <- _.now ~ required "now_cents" Cents.codec
  change <- _.change ~ required "change_bp" Share.codec
  official' <- _.official ~ optional "official" costCodec
  in { before, now, change, official: official' }

costCodec :: JsonCodec Official
costCodec = Codec.object "Official" ado
  amount <- _.amount ~ required "amount_cents" Cents.codec
  change <- _.change ~ required "change_bp" Share.codec
  until <- _.until ~ required "until" Calendar.monthCodec
  in { amount, change, until }

changeCodec :: JsonCodec Change
changeCodec = Codec.object "Change" ado
  description <- _.description ~ required "description" Codec.string
  unit <- _.unit ~ required "unit" Codec.string
  first <- _.first ~ required "first" priceCodec
  latest <- _.latest ~ required "latest" priceCodec
  increase <- _.increase ~ required "increase_cents" Cents.codec
  change <- _.change ~ required "change_bp" Share.codec
  in { description, unit, first, latest, increase, change }
