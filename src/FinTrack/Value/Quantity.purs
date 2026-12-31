-- | How much of a product was bought, in units or in kilograms.
module FinTrack.Value.Quantity
  ( Quantity
  , codec
  , format
  ) where

import Prelude

import Data.Codec.Argonaut (JsonCodec)
import Data.Profunctor (dimap)
import FinTrack.Value.Whole as Whole
import JS.BigInt (BigInt)

-- | A quantity with four decimal places, kept as a whole number.
newtype Quantity = Quantity BigInt

derive newtype instance Eq Quantity
derive newtype instance Show Quantity

-- | Reads and writes a quantity as the services do.
codec :: JsonCodec Quantity
codec = dimap (\(Quantity whole) -> whole) Quantity Whole.codec

-- | Writes a quantity, such as `0,435`.
format :: Quantity -> String
format (Quantity amount) = formatImpl amount

foreign import formatImpl :: BigInt -> String
