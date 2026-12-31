-- | Helpers to write JSON in a test.
module Test.Json
  ( edited
  , includes
  , json
  , list
  ) where

import Prelude

import Data.Argonaut.Core (Json)
import Data.Argonaut.Core as Json
import Data.Argonaut.Parser (jsonParser)
import Data.Array as Array
import Data.Either (either)
import Data.Foldable (and)
import Data.Maybe (Maybe(..), maybe)
import Data.Tuple (uncurry)
import Foreign.Object as Object

-- | Reads a JSON that the test wrote. One with a mistake becomes `null`.
json :: String -> Json
json = either (const Json.jsonNull) identity <<< jsonParser

list :: Array Json -> Json
list = Json.fromArray

-- | Changes some properties of an object.
edited :: String -> Json -> Json
edited changes original = case Json.toObject (json changes), Json.toObject original of
  Just new, Just old -> Json.fromObject (Object.union new old)
  _, _ -> original

-- | Whether a JSON has everything that another one has, and maybe more properties.
includes :: Json -> Json -> Boolean
includes expected actual = case Json.toObject expected, Json.toArray expected of
  Just properties, _ -> and
    ( uncurry (\name wanted -> maybe false (includes wanted) (Object.lookup name =<< Json.toObject actual))
        <$> (Object.toUnfoldable properties :: Array _)
    )
  _, Just wanted -> maybe false (allInclude wanted) (Json.toArray actual)
  _, _ -> expected == actual
  where
  allInclude wanted found = Array.length wanted == Array.length found
    && and (Array.zipWith includes wanted found)
