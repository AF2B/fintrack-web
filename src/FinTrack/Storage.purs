-- | What the browser keeps between visits. It may be forbidden or full: whoever saves
-- | something that matters has to look at the answer.
module FinTrack.Storage
  ( load
  , remove
  , save
  ) where

import Prelude

import Data.Argonaut.Core (stringify)
import Data.Argonaut.Parser (jsonParser)
import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Either (hush)
import Data.Maybe (Maybe)
import Data.Nullable (Nullable)
import Data.Nullable as Nullable
import Effect (Effect)

-- | Reads a value. Nothing when there is none, or when another version of the site wrote it.
load :: forall value. String -> JsonCodec value -> Effect (Maybe value)
load name codec = do
  text <- Nullable.toMaybe <$> loadImpl name
  pure (hush <<< Codec.decode codec =<< hush <<< jsonParser =<< text)

-- | Keeps a value, and tells whether the browser accepted it.
save :: forall value. String -> JsonCodec value -> value -> Effect Boolean
save name codec = saveImpl name <<< stringify <<< Codec.encode codec

-- | Forgets a value.
foreign import remove :: String -> Effect Unit

foreign import loadImpl :: String -> Effect (Nullable String)

foreign import saveImpl :: String -> String -> Effect Boolean
