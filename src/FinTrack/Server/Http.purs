-- | Requests to the gateway.
module FinTrack.Server.Http
  ( Method(..)
  , Payload
  , Request
  , addressOf
  , ask
  , fileBody
  , filesBody
  , get
  , inTime
  , jsonBody
  , noBody
  , once
  , save
  , send
  , withQuery
  ) where

import Prelude

import Control.Alt ((<|>))
import Control.Monad.Except (ExceptT(..), except, runExceptT)
import Control.Parallel (parallel, sequential)
import Data.Argonaut.Core (Json)
import Data.Argonaut.Core as Json
import Data.Argonaut.Parser (jsonParser)
import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Either (Either(..), hush)
import Data.Foldable (oneOf)
import Data.Int as Int
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Nullable (Nullable)
import Data.Nullable as Nullable
import Data.Time.Duration (Milliseconds(..))
import Data.Tuple (Tuple(..))
import Effect (Effect)
import Effect.Aff (Aff, delay, effectCanceler, makeAff)
import Effect.Class (liftEffect)
import FinTrack.Server.Failure (Failure(..), FileLine, Refusal)
import FinTrack.Value.Id (RequestKey)
import FinTrack.Value.Id as Id
import Foreign.Object (Object)
import Foreign.Object as Object
import Web.File.Blob (Blob)
import Web.File.File (File)

-- | A conversation with the gateway, which may fail.
type Request = ExceptT Failure Aff

-- | What to do with a resource.
data Method = Get | Post | Put | Delete

-- | What a request carries.
foreign import data Payload :: Type

-- | Nothing to carry.
foreign import noBody :: Payload

-- | A value.
foreign import jsonBody :: Json -> Payload

-- | One file, as it is.
foreign import fileBody :: Blob -> Payload

-- | Several files at once.
foreign import filesBody :: Array File -> Payload

-- | Names what is being created: sending it again creates nothing.
once :: RequestKey -> Payload -> Payload
once key = onceImpl (Id.toText key)

-- | The address of a resource for the browser, such as the one of a picture.
addressOf :: String -> String
addressOf path = basePath <> path

basePath :: String
basePath = "/api"

-- | Reads a resource.
get :: forall a. String -> JsonCodec a -> Request a
get path = ask Get path noBody

-- | Sends a change that has nothing to answer.
send :: Method -> String -> Payload -> Request Unit
send method path payload = void (exchange WantsText method path payload)

-- | Sends a change and reads what the services say about it.
ask :: forall a. Method -> String -> Payload -> JsonCodec a -> Request a
ask method path payload codec = do
  answer <- exchange WantsText method path payload
  except (decoded codec answer.text)

-- | Gives up on a request after a while, as if there were no network. A phone with a weak
-- | signal says that it has one, and waits for minutes.
inTime :: forall a. Request a -> Request a
inTime request = ExceptT $ sequential $ parallel (runExceptT request) <|> parallel tooLate
  where
  tooLate = Left Unreachable <$ delay patience

patience :: Milliseconds
patience = Milliseconds 10000.0

-- | Saves a file of the services in the computer of the person.
save :: String -> String -> Request Unit
save path name = do
  answer <- exchange WantsFile Get path noBody
  liftEffect (saveImpl answer.file name)

decoded :: forall a. JsonCodec a -> String -> Either Failure a
decoded codec text = do
  json <- lmap (const Unreadable) (jsonParser text)
  lmap (const Unreadable) (Codec.decode codec json)

-- | Adds what is being looked for to an address.
withQuery :: String -> Array (Tuple String String) -> String
withQuery path pairs
  | Array.null pairs = path
  | otherwise = path <> "?" <> queryImpl (pair <$> pairs)
      where
      pair (Tuple name value) = [ name, value ]

data Wanted = WantsText | WantsFile

type Answer =
  { status :: Int
  , requestId :: Nullable String
  , text :: String
  , file :: Blob
  }

type Outcomes =
  { answered :: Answer -> Either Failure Answer
  , unreachable :: Either Failure Answer
  , changedFile :: Either Failure Answer
  }

exchange :: Wanted -> Method -> String -> Payload -> Request Answer
exchange wanted method path payload = ExceptT $ makeAff \finish -> do
  cancel <- exchangeImpl outcomes order payload (finish <<< Right)
  pure (effectCanceler cancel)
  where
  order = { method: methodName method, address: addressOf path, wantsFile: isFile wanted }
  outcomes = { answered, unreachable: Left Unreachable, changedFile: Left ChangedFile }

isFile :: Wanted -> Boolean
isFile = case _ of
  WantsFile -> true
  WantsText -> false

methodName :: Method -> String
methodName = case _ of
  Get -> "GET"
  Post -> "POST"
  Put -> "PUT"
  Delete -> "DELETE"

answered :: Answer -> Either Failure Answer
answered answer
  | answer.status >= firstSuccess && answer.status <= lastSuccess = Right answer
  | otherwise = Left (Refused (refusal answer))

firstSuccess :: Int
firstSuccess = 200

lastSuccess :: Int
lastSuccess = 299

refusal :: Answer -> Refusal
refusal answer = case Json.toObject =<< hush (jsonParser answer.text) of
  Nothing -> { status: answer.status, code: proxyCode answer.status, requestId, fields: [], lines: [] }
  Just problem ->
    { status: answer.status
    , code: Json.toString =<< Object.lookup "code" problem
    , requestId
    , fields: Array.mapMaybe Json.toString (listAt "fields" problem)
    , lines: Array.mapMaybe (map fileLine <<< Json.toObject) (listAt "lines" problem)
    }
  where
  requestId = Nullable.toMaybe answer.requestId

-- | The proxies in front of the gateway refuse requests too, without a code.
proxyCode :: Int -> Maybe String
proxyCode = case _ of
  401 -> Just "unauthenticated"
  413 -> Just "too_large"
  502 -> Just "service_unavailable"
  504 -> Just "service_unavailable"
  _ -> Nothing

listAt :: String -> Object Json -> Array Json
listAt name object = fromMaybe [] (Json.toArray =<< Object.lookup name object)

fileLine :: Object Json -> FileLine
fileLine line =
  { source: fromMaybe "" (oneOf [ textAt "file", textAt "sheet" ])
  , line: fromMaybe 0 (Int.fromNumber =<< Json.toNumber =<< Object.lookup "line" line)
  , column: fromMaybe "" (textAt "column")
  }
  where
  textAt name = Json.toString =<< Object.lookup name line

foreign import onceImpl :: String -> Payload -> Payload

foreign import queryImpl :: Array (Array String) -> String

foreign import saveImpl :: Blob -> String -> Effect Unit

foreign import exchangeImpl
  :: Outcomes
  -> { method :: String, address :: String, wantsFile :: Boolean }
  -> Payload
  -> (Either Failure Answer -> Effect Unit)
  -> Effect (Effect Unit)
