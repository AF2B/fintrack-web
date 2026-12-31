-- | Whole numbers of any size. The language has 32 bits for `Int`, and an amount of
-- | money needs more.
module FinTrack.Value.Whole
  ( codec
  , toNumber
  ) where

import Prelude

import Data.Argonaut.Core as Json
import Data.Codec.Argonaut (JsonCodec, JsonDecodeError(..))
import Data.Codec.Argonaut as Codec
import Data.Either (note)
import Data.Maybe (Maybe(..))
import Data.Nullable (Nullable)
import Data.Nullable as Nullable
import JS.BigInt (BigInt)

-- | Reads and writes a whole number that JSON holds exactly.
codec :: JsonCodec BigInt
codec = Codec.codec' decode (Json.fromNumber <<< toNumber)
  where
  decode json = note (TypeMismatch "whole number")
    $ Json.caseJsonNumber Nothing (Nullable.toMaybe <<< wholeFrom) json

-- | The closest decimal number, for a drawing or for a text.
foreign import toNumber :: BigInt -> Number

-- | Nothing for a fraction, and for a number too large to be exact.
foreign import wholeFrom :: Number -> Nullable BigInt
