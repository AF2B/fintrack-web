-- | Parts of a whole, in basis points: 10,000 of them are the whole.
module FinTrack.Value.Share
  ( Share
  , codec
  , format
  , formatChange
  , ofLargest
  , toPercent
  ) where

import Prelude

import Data.Codec.Argonaut (JsonCodec)
import Data.Profunctor (dimap)
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Whole as Whole
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | A share. It may go far beyond the whole: who spent a hundred times the limit has
-- | a share of 1,000,000.
newtype Share = Share BigInt

derive newtype instance Eq Share
derive newtype instance Ord Share
derive newtype instance Show Share

-- | Reads and writes a share as the services do: whole basis points.
codec :: JsonCodec Share
codec = dimap (\(Share whole) -> whole) Share Whole.codec

-- | The size of an amount beside the largest one of a drawing.
ofLargest :: Cents -> Cents -> Share
ofLargest largest amount
  | largest == Cents.zero = Share (BigInt.fromInt 0)
  | otherwise = Share (scaled (Cents.toNumber amount / Cents.toNumber largest))

-- | The length of a bar, in percent. A share beyond the whole fills the bar.
toPercent :: Share -> Number
toPercent (Share basisPoints) =
  min fullPercent (Whole.toNumber basisPoints / basisPointsPerPercent)

-- | Writes a share, such as `12,5%`.
format :: Share -> String
format (Share basisPoints) = formatImpl basisPoints

-- | Writes a change with its sign, such as `+12,5%`.
formatChange :: Share -> String
formatChange (Share basisPoints) = formatChangeImpl basisPoints

fullPercent :: Number
fullPercent = 100.0

basisPointsPerPercent :: Number
basisPointsPerPercent = 100.0

-- | The basis points closest to a fraction of the whole.
foreign import scaled :: Number -> BigInt

foreign import formatImpl :: BigInt -> String

foreign import formatChangeImpl :: BigInt -> String
