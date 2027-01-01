-- | Drives the whole site in a simulated browser, as a person would. The services are
-- | replaced by the answers that each test chooses.
module Test.Site
  ( Answer
  , Answers
  , Place
  , Sent
  , Server
  , accepts
  , alert
  , answerNow
  , article
  , attach
  , attachChanged
  , attribute
  , button
  , checkbox
  , choose
  , chosen
  , click
  , comeBack
  , cutNetwork
  , dialog
  , eventually
  , field
  , fillStorage
  , focused
  , gives
  , giveUpOnFile
  , gone
  , has
  , hasNot
  , heading
  , inTurn
  , isDisabled
  , isEnabled
  , isInvalid
  , isMarked
  , isUnmarked
  , isValid
  , link
  , namesOf
  , navigation
  , onSite
  , onVisits
  , option
  , pageTitle
  , received
  , receivedOnly
  , refuses
  , refusesLines
  , region
  , restoreNetwork
  , row
  , savedFiles
  , sees
  , sentTo
  , showCodes
  , comeBackLater
  , text
  , untouched
  , value
  , write
  , (:=)
  , (\>)
  ) where

import Prelude

import Promise.Aff (Promise, toAffE)
import Data.Argonaut.Core (Json)
import Data.Argonaut.Core as Json
import Data.Array as Array
import Data.Foldable (for_)
import Data.String (Pattern(..), contains, joinWith)
import Data.Tuple (Tuple(..))
import Effect (Effect)
import Effect.Aff (Aff, bracket)
import Effect.Class (liftEffect)
import FinTrack.App as App
import FinTrack.Env as Env
import Foreign.Object as Object
import Halogen as H
import Halogen.Aff as HA
import Halogen.VDom.Driver (runUI)
import Test.Json as TestJson
import Web.DOM (Element)

-- | What the services say to one request.
type Answer = { status :: Int, body :: Json }

-- | The answers of each request, one for each time that it is made. The last one stays.
type Answers = Array (Tuple String (Array Answer))

type Sent = { method :: String, path :: String, body :: Json, key :: String }

-- | The services that a test replaced.
foreign import data Server :: Type

-- | Where something is on the page: a kind of element with a name, inside other ones.
type Place = Array { role :: String, name :: String }

-- | Answers a request always with the same.
infix 8 gives as :=

-- | Something inside a place.
infixl 7 append as \>

gives :: String -> Json -> Tuple String (Array Answer)
gives request body = Tuple request [ { status: 200, body } ]

-- | The services do what was asked, and have nothing to say.
accepts :: String -> Tuple String (Array Answer)
accepts request = Tuple request [ { status: 204, body: Json.jsonNull } ]

-- | The services refuse, with a code and the fields that are wrong.
refuses :: String -> Int -> String -> Array String -> Tuple String (Array Answer)
refuses request status code fields = Tuple request [ { status, body } ]
  where
  body = Json.fromObject $ Object.fromFoldable
    [ Tuple "code" (Json.fromString code)
    , Tuple "fields" (Json.fromArray (Json.fromString <$> fields))
    ]

-- | The services refuse a file, and tell each line to fix.
refusesLines :: String -> Json -> Tuple String (Array Answer)
refusesLines request lines = Tuple request [ { status: 422, body } ]
  where
  body = Json.fromObject $ Object.fromFoldable
    [ Tuple "code" (Json.fromString "invalid_value"), Tuple "lines" lines ]

-- | A request that is not always answered with the same.
inTurn :: String -> Array (Tuple String (Array Answer)) -> Tuple String (Array Answer)
inTurn request steps = Tuple request (Array.concatMap (\(Tuple _ known) -> known) steps)

-- | Opens the site at an address, and closes it when the test ends.
onSite :: String -> Answers -> (Server -> Aff Unit) -> Aff Unit
onSite address answers visit = onVisits address answers [ visit ]

-- | Opens the site several times, one after the other, in the same browser: what it keeps
-- | is there in the next visit.
onVisits :: String -> Answers -> Array (Server -> Aff Unit) -> Aff Unit
onVisits address answers visits = bracket (liftEffect (startServer answers)) (const forget) \server ->
  for_ visits \visit -> bracket open identity (const (visit server))
  where
  forget = liftEffect (forgetBrowser *> resetClock)
  open = do
    liftEffect (goTo address)
    env <- liftEffect Env.new
    body <- HA.awaitBody
    { dispose } <- runUI (H.hoist (Env.run env) App.component) unit body
    pure (dispose *> liftEffect clearPage)

-- | Changes what the services say from now on.
answerNow :: Server -> Answers -> Aff Unit
answerNow server answers = liftEffect (answerImpl server answers)

-- | Every request until now.
sentTo :: Server -> Aff (Array Sent)
sentTo server = liftEffect (sentImpl server)

-- | Waits for a request whose body has these values. It may have more.
received :: Server -> String -> Json -> Aff Unit
received server request expected = eventually (request <> " with " <> Json.stringify expected) do
  known <- sentImpl server
  pure (Array.any (\one -> nameOf one == request && TestJson.includes expected one.body) known)

-- | Waits for the bodies of a request to be exactly these.
receivedOnly :: Server -> String -> Array Json -> Aff Unit
receivedOnly server request expected =
  eventually (request <> " only with " <> Json.stringify (Json.fromArray expected)) do
    known <- sentImpl server
    pure (map _.body (Array.filter ((_ == request) <<< nameOf) known) == expected)

-- | Nothing was changed yet: the site only read.
untouched :: Server -> Aff Unit
untouched server = eventually "only reads" (Array.all ((_ == "GET") <<< _.method) <$> sentImpl server)

nameOf :: Sent -> String
nameOf { method, path } = method <> " " <> path

button :: String -> Place
button = place "button"

checkbox :: String -> Place
checkbox = place "checkbox"

link :: String -> Place
link = place "link"

option :: String -> Place
option = place "option"

-- | A field with its label.
field :: String -> Place
field = place "field"

row :: String -> Place
row = place "row"

dialog :: String -> Place
dialog = place "dialog"

region :: String -> Place
region = place "region"

article :: String -> Place
article = place "article"

heading :: String -> Place
heading = place "heading"

navigation :: String -> Place
navigation = place "navigation"

-- | The warning that is on the page.
alert :: Place
alert = place "alert" ""

text :: String -> Place
text = place "text"

place :: String -> String -> Place
place role name = [ { role, name } ]

-- | Waits for something to be on the page, only once.
sees :: Place -> Aff Unit
sees = void <<< find

find :: Place -> Aff Element
find = toAffE <<< findImpl

-- | Waits for something to leave the page.
gone :: Place -> Aff Unit
gone = toAffE <<< goneImpl

-- | The names of everything of a kind, in the order of the page.
namesOf :: Place -> Aff (Array String)
namesOf = liftEffect <<< namesImpl

click :: Place -> Aff Unit
click target = isEnabled target *> with clickImpl target

-- | Types a text in the place of what was there.
write :: String -> Place -> Aff Unit
write = with <<< writeImpl

-- | Chooses an option by what it says.
choose :: String -> Place -> Aff Unit
choose = with <<< chooseImpl

-- | Chooses files of the computer.
attach :: Array String -> Place -> Aff Unit
attach = with <<< attachImpl

-- | Chooses a file that changes right after, so the browser does not read it anymore.
attachChanged :: String -> Place -> Aff Unit
attachChanged = with <<< attachChangedImpl

-- | Closes the window of the system without choosing any file.
giveUpOnFile :: Place -> Aff Unit
giveUpOnFile = with giveUpImpl

with :: (Element -> Effect Unit) -> Place -> Aff Unit
with act = liftEffect <<< act <=< find

has :: Place -> String -> Aff Unit
has = check "has the text" \expected -> map (contains (Pattern expected)) <<< contentsImpl

hasNot :: Place -> String -> Aff Unit
hasNot = check "has not the text" \expected -> map (not <<< contains (Pattern expected)) <<< contentsImpl

value :: Place -> String -> Aff Unit
value = check "has the value" \expected -> map (_ == expected) <<< valueImpl

chosen :: Place -> String -> Aff Unit
chosen = check "has the choice" \expected -> map (_ == expected) <<< chosenImpl

-- | Waits for an attribute of the element to have a value.
attribute :: String -> Place -> String -> Aff Unit
attribute name = check ("has as " <> name) \expected -> map (_ == expected) <<< attributeImpl name

isDisabled :: Place -> Aff Unit
isDisabled = is "disabled" disabledImpl

isEnabled :: Place -> Aff Unit
isEnabled = is "enabled" (map not <<< disabledImpl)

isInvalid :: Place -> Aff Unit
isInvalid = is "invalid" invalidImpl

isValid :: Place -> Aff Unit
isValid = is "valid" (map not <<< invalidImpl)

isMarked :: Place -> Aff Unit
isMarked = is "marked" checkedImpl

isUnmarked :: Place -> Aff Unit
isUnmarked = is "unmarked" (map not <<< checkedImpl)

focused :: Place -> Aff Unit
focused = is "focused" focusedImpl

is :: String -> (Element -> Effect Boolean) -> Place -> Aff Unit
is state holds target = check ("is " <> state) (const holds) target ""

check :: String -> (String -> Element -> Effect Boolean) -> Place -> String -> Aff Unit
check what holds target expected = do
  element <- find target
  eventually (describe target <> " " <> what <> " " <> expected)
    (holds expected element)

describe :: Place -> String
describe = joinWith " in it, " <<< map \{ role, name } -> role <> " “" <> name <> "”"

eventually :: String -> Effect Boolean -> Aff Unit
eventually message condition = toAffE (eventuallyImpl message condition)

-- | The person comes back to the site a minute later.
comeBackLater :: Aff Unit
comeBackLater = liftEffect (passAMinute *> comeBack)

foreign import startServer :: Answers -> Effect Server
foreign import answerImpl :: Server -> Answers -> Effect Unit
foreign import sentImpl :: Server -> Effect (Array Sent)
foreign import goTo :: String -> Effect Unit
foreign import clearPage :: Effect Unit
foreign import forgetBrowser :: Effect Unit

-- | From now on no request arrives.
foreign import cutNetwork :: Server -> Effect Unit

-- | The requests arrive again. The site only finds out when it tries.
foreign import restoreNetwork :: Server -> Effect Unit

-- | The browser has no room for anything else.
foreign import fillStorage :: Effect Unit

-- | What the tab of the browser is called.
foreign import pageTitle :: Effect String

-- | The files that were saved in the computer.
foreign import savedFiles :: Effect (Array String)

-- | The person comes back to the site.
foreign import comeBack :: Effect Unit

-- | Puts a camera in the computer, which sees each code in its turn.
foreign import showCodes :: Array String -> Effect { closings :: Effect Int }

foreign import attachChangedImpl :: String -> Element -> Effect Unit
foreign import giveUpImpl :: Element -> Effect Unit
foreign import passAMinute :: Effect Unit
foreign import resetClock :: Effect Unit
foreign import findImpl :: Place -> Effect (Promise Element)
foreign import goneImpl :: Place -> Effect (Promise Unit)
foreign import namesImpl :: Place -> Effect (Array String)
foreign import eventuallyImpl :: String -> Effect Boolean -> Effect (Promise Unit)
foreign import clickImpl :: Element -> Effect Unit
foreign import writeImpl :: String -> Element -> Effect Unit
foreign import chooseImpl :: String -> Element -> Effect Unit
foreign import attachImpl :: Array String -> Element -> Effect Unit
foreign import contentsImpl :: Element -> Effect String
foreign import valueImpl :: Element -> Effect String
foreign import chosenImpl :: Element -> Effect String
foreign import attributeImpl :: String -> Element -> Effect String
foreign import disabledImpl :: Element -> Effect Boolean
foreign import invalidImpl :: Element -> Effect Boolean
foreign import checkedImpl :: Element -> Effect Boolean
foreign import focusedImpl :: Element -> Effect Boolean
