-- | Categories of the entries.
module FinTrack.Server.Categories
  ( Category
  , CategoryInput
  , Suggestion
  , categories
  , categoriesCodec
  , create
  , isCustom
  , remove
  , suggest
  ) where

import Prelude

import Data.Codec ((~))
import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Maybe (Maybe, isJust)
import Data.String (Pattern(..))
import Data.String as String
import Data.Tuple (Tuple(..))
import FinTrack.Server.Codec (optional, orElse, required)
import FinTrack.Server.Entries (Direction)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import FinTrack.Value.Id (CategoryId)
import FinTrack.Value.Id as Id

-- | What an entry is about. A removed one still names its old entries.
type Category =
  { id :: CategoryId
  , label :: String
  , icon :: String
  , removed :: Boolean
  , income :: Boolean -- ^ what usually comes in, such as a salary
  }

-- | What a person tells about a new category.
type CategoryInput = { label :: String, icon :: String }

-- | What an entry probably is.
type Suggestion = { category :: CategoryId, direction :: Direction }

-- | Whether a person created the category. The ones of the system stay.
isCustom :: Category -> Boolean
isCustom { id } = isJust (String.stripPrefix (Pattern "custom-") (Id.toText id))

categories :: Request (Array Category)
categories = Http.get "/categories" categoriesCodec

create :: CategoryInput -> Request Unit
create = Http.send Post "/categories" <<< Http.jsonBody <<< Codec.encode inputCodec

remove :: CategoryId -> Request Unit
remove id = Http.send Delete ("/categories/" <> Id.toText id) Http.noBody

-- | Asks what an entry probably is. Nothing when nobody can tell.
suggest :: String -> Request (Maybe Suggestion)
suggest description = suggestion <$> Http.get path answerCodec
  where
  path = Http.withQuery "/categories/suggestion" [ Tuple "description" description ]
  suggestion answer = { category: _, direction: _ } <$> answer.category <*> answer.direction

answerCodec :: JsonCodec { category :: Maybe CategoryId, direction :: Maybe Direction }
answerCodec = Codec.object "Suggestion" ado
  category <- _.category ~ optional "category" Id.codec
  direction <- _.direction ~ optional "direction" Entries.directionCodec
  in { category, direction }

inputCodec :: JsonCodec CategoryInput
inputCodec = Codec.object "Category" ado
  label <- _.label ~ required "label" Codec.string
  icon <- _.icon ~ required "icon" Codec.string
  in { label, icon }

categoriesCodec :: JsonCodec (Array Category)
categoriesCodec = Codec.array $ Codec.object "Category" ado
  id <- _.id ~ required "id" Id.codec
  label <- _.label ~ required "label" Codec.string
  icon <- _.icon ~ required "icon" Codec.string
  removed <- _.removed ~ required "removed" Codec.boolean
  income <- _.income ~ orElse false (optional "income" Codec.boolean)
  in { id, label, icon, removed, income }
