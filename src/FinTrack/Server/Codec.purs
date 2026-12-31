-- | Pieces that describe the JSON of the services. Each description reads and writes,
-- | so the two directions cannot disagree.
module FinTrack.Server.Codec
  ( enumeration
  , optional
  , orElse
  , required
  ) where

import Prelude

import Data.Argonaut.Core as Json
import Data.Codec as C
import Data.Codec.Argonaut (JPropCodec, JsonCodec, JsonDecodeError(..))
import Data.Codec.Argonaut as Codec
import Data.Either (Either(..))
import Data.Bifunctor (bimap)
import Data.Foldable (find)
import Data.List (List(..), (:))
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Profunctor (dimap)
import Data.Tuple (Tuple(..))
import Foreign.Object as Object

-- | A property that every answer has.
required :: forall a. String -> JsonCodec a -> JPropCodec a
required = Codec.prop

-- | A property that may be missing, or `null`.
optional :: forall a. String -> JsonCodec a -> JPropCodec (Maybe a)
optional name codec = C.codec decode encode
  where
  decode object = case Object.lookup name object of
    Nothing -> Right Nothing
    Just value
      | Json.isNull value -> Right Nothing
      | otherwise -> bimap (AtKey name) Just (C.decode codec value)
  encode = case _ of
    Nothing -> Nil
    Just value -> Tuple name (C.encode codec value) : Nil

-- | A property that the services leave out when it has its usual value.
orElse :: forall a. Eq a => a -> JPropCodec (Maybe a) -> JPropCodec a
orElse usual = dimap unusual (fromMaybe usual)
  where
  unusual value
    | value == usual = Nothing
    | otherwise = Just value

-- | A closed set of values, each one with the code that the services use.
enumeration :: forall a. String -> Array a -> (a -> String) -> JsonCodec a
enumeration name values code = Codec.prismaticCodec name read code Codec.string
  where
  read text = find (\value -> code value == text) values
