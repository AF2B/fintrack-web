-- | Amounts of money in cents. The site shows them and never adds them up: the
-- | services do.
module FinTrack.Value.Cents
  ( Cents
  , absolute
  , codec
  , digits
  , format
  , isPositive
  , negated
  , read
  , readSigned
  , toNumber
  , write
  , zero
  ) where

import Prelude hiding (zero)

import Data.Codec.Argonaut (JsonCodec)
import Data.Maybe (Maybe(..))
import Data.Nullable (Nullable)
import Data.Nullable as Nullable
import Data.Profunctor (dimap)
import Data.String (Pattern(..))
import Data.String as String
import FinTrack.Value.Whole as Whole
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | An amount in cents.
newtype Cents = Cents BigInt

derive newtype instance Eq Cents
derive newtype instance Ord Cents
derive newtype instance Show Cents

-- | No money at all.
zero :: Cents
zero = Cents (BigInt.fromInt 0)

-- | Reads and writes an amount as the services do: a whole number.
codec :: JsonCodec Cents
codec = dimap (\(Cents whole) -> whole) Cents Whole.codec

isPositive :: Cents -> Boolean
isPositive = (_ > zero)

isNegative :: Cents -> Boolean
isNegative = (_ < zero)

-- | The amount without its sign.
absolute :: Cents -> Cents
absolute amount
  | isNegative amount = negated amount
  | otherwise = amount

-- | The amount with the opposite sign.
negated :: Cents -> Cents
negated (Cents amount) = Cents (negate amount)

-- | The place of an amount in a drawing.
toNumber :: Cents -> Number
toNumber (Cents amount) = Whole.toNumber amount

-- | Writes an amount as an address holds it, such as `123450`.
digits :: Cents -> String
digits (Cents amount) = BigInt.toString amount

-- | Reads an amount that a person typed, such as `1.234,56`, `1234,5` or `R$ 10`. No
-- | decimal number is involved. Nothing when it is not an amount.
read :: String -> Maybe Cents
read typed = Cents <$> Nullable.toMaybe (readImpl typed)

-- | Reads an amount that may start with a minus sign. An empty text is zero.
readSigned :: String -> Maybe Cents
readSigned "" = Just zero
readSigned typed = case withoutMinus typed of
  Just rest -> negated <$> read rest
  Nothing -> read typed

-- | A person may type the sign of the keyboard, or paste the one of a statement.
withoutMinus :: String -> Maybe String
withoutMinus typed = case String.stripPrefix (Pattern "-") typed of
  Just rest -> Just rest
  Nothing -> String.stripPrefix (Pattern "−") typed

-- | Writes an amount for a person to read, such as `R$ 1.234,50`.
format :: Cents -> String
format (Cents amount) = formatImpl amount

-- | Writes an amount in the form that `readSigned` reads, such as `1.234,50`.
write :: Cents -> String
write (Cents amount) = writeImpl amount

foreign import readImpl :: String -> Nullable BigInt

foreign import formatImpl :: BigInt -> String

foreign import writeImpl :: BigInt -> String
