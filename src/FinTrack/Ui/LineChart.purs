-- | A line of an amount over time, with the same numbers in a table.
module FinTrack.Ui.LineChart
  ( Before
  , Line
  , Point
  , Slot
  , draw
  , nearest
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (minimumBy)
import Data.Maybe (Maybe(..), fromMaybe, isJust, maybe)
import Data.Ord (abs)
import Data.String (joinWith)
import Data.Tuple (Tuple(..), snd)
import Effect.Class (liftEffect)
import Effect (Effect)
import FinTrack.Env (AppM)
import FinTrack.Ui.Html (classes, css, maybeHtml, onEvent, style)
import FinTrack.Ui.Table as Table
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Words.Charts as Words
import Halogen as H
import Halogen.HTML as HH
import Halogen.HTML.Properties as HP
import Halogen.HTML.Properties.ARIA as ARIA
import Type.Proxy (Proxy(..))
import Web.Event.Event (Event)

type Point = { position :: Number, amount :: Cents, label :: String }

-- | How the line was, drawn behind the one of now.
type Before = { label :: String, amounts :: Array Cents }

type Line =
  { label :: String -- ^ what the amount is
  , moment :: String -- ^ title of the column with the moments
  , points :: Array Point -- ^ in order
  , before :: Maybe Before
  }

type Slot = forall query. H.Slot query Void Unit

type State = { line :: Line, active :: Maybe Int }

data Action
  = Receive Line
  | Point Event
  | Leave

type Range = { highest :: Number, lowest :: Number }

draw :: forall action slots. Line -> H.ComponentHTML action (lineChart :: Slot | slots) AppM
draw = HH.slot_ (Proxy @"lineChart") unit component

component :: forall query. H.Component query Line Void AppM
component = H.mkComponent
  { initialState: \line -> { line, active: Nothing }
  , render
  , eval: H.mkEval H.defaultEval { handleAction = handle, receive = Just <<< Receive }
  }

handle :: Action -> H.HalogenM State Action () Void AppM Unit
handle = case _ of
  Receive line -> H.modify_ _ { line = line, active = Nothing }
  Point event -> do
    percent <- liftEffect (pointedImpl event)
    H.modify_ \state -> state { active = nearest percent (lefts state.line.points) }
  Leave -> H.modify_ _ { active = Nothing }

-- | How far a value is from the start of a range, in percent; the middle when the range
-- | is a single value.
percentOf :: Number -> Number -> Number -> Number
percentOf start end value
  | start == end = full / 2.0
  | otherwise = (value - start) / (end - start) * full

full :: Number
full = 100.0

-- | The place of the closest value.
nearest :: Number -> Array Number -> Maybe Int
nearest target values = snd <$> minimumBy (comparing distance) (Array.mapWithIndex (flip Tuple) values)
  where
  distance (Tuple value _) = abs (value - target)

-- | The amounts beside the chart. Zero is one of them when its label has room.
scale :: Array Cents -> Array Cents
scale amounts = Array.nub (if hasRoom then [ highest, Cents.zero, lowest ] else [ highest, lowest ])
  where
  highest = Array.foldl max Cents.zero amounts
  lowest = Array.foldl min Cents.zero amounts
  zero = percentOf (Cents.toNumber highest) (Cents.toNumber lowest) 0.0
  hasRoom = zero >= labelRoom && zero <= full - labelRoom

-- | The height of a label of the scale, in percent of the chart.
labelRoom :: Number
labelRoom = 9.0

-- | Zero is always in sight, so that the height of the line never misleads.
rangeOf :: Line -> Range
rangeOf line = { highest: Cents.toNumber highest, lowest: Cents.toNumber lowest }
  where
  amounts = everyAmount line
  highest = Array.foldl max Cents.zero amounts
  lowest = Array.foldl min Cents.zero amounts

everyAmount :: Line -> Array Cents
everyAmount { points, before } = map _.amount points <> maybe [] _.amounts before

lefts :: Array Point -> Array Number
lefts points = map (percentOf first last <<< _.position) points
  where
  first = maybe 0.0 _.position (Array.head points)
  last = maybe 0.0 _.position (Array.last points)

topOf :: Range -> Cents -> Number
topOf { highest, lowest } = percentOf highest lowest <<< Cents.toNumber

render :: forall widget. State -> HH.HTML widget Action
render state@{ line } = HH.figure [ css "line-chart" ]
  [ maybeHtml line.before \before -> HH.figcaption [ css "line-chart-legend" ]
      [ HH.span [ css "line-chart-key-before" ] [ HH.text before.label ]
      , HH.span [ css "line-chart-key" ] [ HH.text line.label ]
      ]
  , plot state
  , HH.details [ css "line-chart-details" ]
      [ HH.summary_ [ HH.text Words.asTable ], asTable line ]
  ]

plot :: forall widget. State -> HH.HTML widget Action
plot { line, active } = HH.div [ css "line-chart-chart" ]
  [ HH.div [ css "line-chart-scale", ARIA.hidden "true" ] (map scaleLabel (scale (everyAmount line)))
  , HH.div
      [ css "line-chart-plot"
      , onEvent "pointermove" Point
      , onEvent "pointerdown" Point
      , onEvent "pointerleave" (const Leave)
      ]
      ([ picture line ] <> onlyDot <> maybe [] (tip line) (Array.index placed =<< active))
  , HH.div [ css "line-chart-moments", ARIA.hidden "true" ] (map moment ends)
  ]
  where
  range = rangeOf line
  placed = placedPoints line
  onlyDot = if Array.length placed == 1 then map dot placed else []
  scaleLabel amount = HH.span [ style ("top: " <> show (topOf range amount) <> "%") ]
    [ HH.text (Cents.format amount) ]
  moment point = HH.span_ [ HH.text point.label ]
  ends = case Array.head line.points, Array.last line.points of
    Just first, Just last | Array.length line.points > 1 -> [ first, last ]
    Just first, _ -> [ first ]
    Nothing, _ -> []

type Placed = { point :: Point, before :: Maybe Cents, left :: Number, top :: Number }

placedPoints :: Line -> Array Placed
placedPoints line@{ points, before } = Array.mapWithIndex place (Array.zip points (lefts points))
  where
  range = rangeOf line
  place index (Tuple point left) =
    { point, before: before >>= \{ amounts } -> Array.index amounts index, left, top: topOf range point.amount }

picture :: forall widget. Line -> HH.HTML widget Action
picture line = svg "svg"
  [ attribute "role" "img"
  , attribute "aria-label" line.label
  , attribute "viewBox" "0 0 100 100"
  , attribute "preserveAspectRatio" "none"
  , attribute "class" "line-chart-svg"
  ]
  ( [ svg "line"
        [ attribute "x1" "0"
        , attribute "x2" "100"
        , attribute "y1" zero
        , attribute "y2" zero
        , attribute "class" "line-chart-zero"
        ]
        []
    ]
      <> (if isJust line.before then [ polyline "line-chart-before" beforeTop ] else [])
      <> [ polyline "line-chart-line" _.top ]
  )
  where
  range = rangeOf line
  zero = show (topOf range Cents.zero)
  beforeTop = topOf range <<< fromMaybe Cents.zero <<< _.before
  polyline name top = svg "polyline"
    [ attribute "points" (joinWith " " (map (corner top) (placedPoints line))), attribute "class" name ]
    []
  corner top placed = show placed.left <> "," <> show (top placed)

svg
  :: forall widget action
   . String
  -> Array (HP.IProp () action)
  -> Array (HH.HTML widget action)
  -> HH.HTML widget action
svg name = HH.elementNS (HH.Namespace "http://www.w3.org/2000/svg") (HH.ElemName name)

attribute :: forall action. String -> String -> HP.IProp () action
attribute name = HP.attr (HH.AttrName name)

dot :: forall widget action. Placed -> HH.HTML widget action
dot { left, top } = HH.span
  [ css "line-chart-dot", style ("left: " <> show left <> "%; top: " <> show top <> "%") ]
  []

-- | The numbers of the moment under the pointer.
tip :: forall widget action. Line -> Placed -> Array (HH.HTML widget action)
tip line placed@{ point, left } =
  [ HH.span [ css "line-chart-cursor", place ] []
  , dot placed
  , HH.span [ classes [ if left > full / 2.0 then "line-chart-tip-left" else "line-chart-tip-right" ], place ]
      [ HH.strong_ [ HH.text (Cents.format point.amount) ]
      , maybeHtml (beforeText <$> line.before <*> placed.before) \text -> HH.span_ [ HH.text text ]
      , HH.text point.label
      ]
  ]
  where
  place = style ("left: " <> show left <> "%")
  beforeText before amount = before.label <> " " <> Cents.format amount

asTable :: forall widget. Line -> HH.HTML widget Action
asTable line = Table.scrolling (show <<< _.point.position) columns (placedPoints line)
  where
  columns = [ Table.text line.moment \{ point } -> [ HH.text point.label ] ]
    <> beforeColumn
    <> [ Table.number line.label \{ point } -> [ HH.text (Cents.format point.amount) ] ]
  beforeColumn = case line.before of
    Nothing -> []
    Just { label } ->
      [ Table.number label \placed -> [ HH.text (Cents.format (fromMaybe Cents.zero placed.before)) ] ]

foreign import pointedImpl :: Event -> Effect Number
