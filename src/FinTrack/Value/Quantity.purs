-- | How much of a product was bought, in units or in kilograms.
module FinTrack.Value.Quantity
  ( Quantity
  , codec
  , format
  , read
  ) where

import Prelude

import Data.Codec.Argonaut (JsonCodec)
import Data.Maybe (Maybe)
import Data.Nullable (Nullable)
import Data.Nullable as Nullable
import Data.Profunctor (dimap)
import FinTrack.Value.Whole as Whole
import JS.BigInt (BigInt)

-- | A quantity with four decimal places, kept as a whole number.
newtype Quantity = Quantity BigInt

derive newtype instance Eq Quantity
derive newtype instance Ord Quantity
derive newtype instance Show Quantity

-- | Reads and writes a quantity as the services do.
codec :: JsonCodec Quantity
codec = dimap (\(Quantity whole) -> whole) Quantity Whole.codec

-- | Reads a quantity that a person typed, such as `2` or `0,435`. Nothing when it is not one,
-- | when it is zero, or when it is more than the services accept.
read :: String -> Maybe Quantity
read typed = Quantity <$> Nullable.toMaybe (readImpl typed)

-- | Writes a quantity, such as `0,435`.
format :: Quantity -> String
format (Quantity amount) = formatImpl amount

foreign import readImpl :: String -> Nullable BigInt

foreign import formatImpl :: BigInt -> String
