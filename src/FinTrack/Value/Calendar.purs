-- | Days and months of the calendar.
module FinTrack.Value.Calendar
  ( Day
  , Moment
  , Month
  , addDays
  , addMonths
  , dayCodec
  , dayOfMonth
  , dayText
  , firstDay
  , formatDay
  , formatMoment
  , formatMonth
  , formatShortMonth
  , momentCodec
  , monthCodec
  , monthOf
  , monthText
  , position
  , readDay
  , readMonth
  , today
  ) where

import Prelude

import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Int as Int
import Data.Maybe (Maybe(..), fromMaybe)
import Data.String as String
import Data.String.Regex (Regex)
import Data.String.Regex as Regex
import Data.String.Regex.Flags (noFlags)
import Data.String.Regex.Unsafe (unsafeRegex)
import Effect (Effect)

-- | A day, such as `2026-04-30`. The text sorts as the calendar does.
newtype Day = Day String

derive newtype instance Eq Day
derive newtype instance Ord Day
derive newtype instance Show Day

-- | A month of a year, such as `2026-04`.
newtype Month = Month String

derive newtype instance Eq Month
derive newtype instance Ord Month
derive newtype instance Show Month

-- | An instant, such as `2026-04-30T13:30:00Z`.
newtype Moment = Moment String

derive newtype instance Eq Moment

dayPattern :: Regex
dayPattern = unsafeRegex "^\\d{4}-(0[1-9]|1[0-2])-(0[1-9]|[12]\\d|3[01])$" noFlags

monthPattern :: Regex
monthPattern = unsafeRegex "^\\d{4}-(0[1-9]|1[0-2])$" noFlags

monthLength :: Int
monthLength = String.length "2026-04"

-- | Reads a day as a date field writes it. Nothing when the day does not exist.
readDay :: String -> Maybe Day
readDay text
  | Regex.test dayPattern text && existsImpl text = Just (Day text)
  | otherwise = Nothing

-- | Reads a month as a month field writes it.
readMonth :: String -> Maybe Month
readMonth text
  | Regex.test monthPattern text = Just (Month text)
  | otherwise = Nothing

-- | Writes a day in the form that `readDay` reads.
dayText :: Day -> String
dayText (Day text) = text

-- | Writes a month in the form that `readMonth` reads.
monthText :: Month -> String
monthText (Month text) = text

dayCodec :: JsonCodec Day
dayCodec = Codec.prismaticCodec "Day" readDay dayText Codec.string

monthCodec :: JsonCodec Month
monthCodec = Codec.prismaticCodec "Month" readMonth monthText Codec.string

momentCodec :: JsonCodec Moment
momentCodec = Codec.prismaticCodec "Moment" readMoment (\(Moment text) -> text) Codec.string
  where
  readMoment text = if isMomentImpl text then Just (Moment text) else Nothing

-- | The month of a day.
monthOf :: Day -> Month
monthOf (Day text) = Month (String.take monthLength text)

-- | The number of a day in its month.
dayOfMonth :: Day -> Int
dayOfMonth (Day text) = fromMaybe 1 (Int.fromString (String.drop (monthLength + 1) text))

-- | The first day of a month.
firstDay :: Month -> Day
firstDay (Month text) = Day (text <> "-01")

-- | The day that comes some days later.
addDays :: Int -> Day -> Day
addDays count (Day text) = Day (addDaysImpl count text)

-- | The month that comes some months later.
addMonths :: Int -> Month -> Month
addMonths count (Month text) = Month (addMonthsImpl count text)

-- | The place of a day in a drawing: equal distances are equal times.
position :: Day -> Number
position (Day text) = positionImpl text

-- | The day of the clock of this computer.
today :: Effect Day
today = Day <$> todayImpl

-- | Writes a day, such as `30/04/2026`.
formatDay :: Day -> String
formatDay (Day text) = formatDayImpl text

-- | Writes an instant as the clock of this computer shows it, such as
-- | `30/04/2026, 10:30`.
formatMoment :: Moment -> String
formatMoment (Moment text) = formatMomentImpl text

-- | Writes a month, such as `abril de 2026`.
formatMonth :: Month -> String
formatMonth (Month text) = formatMonthImpl text

-- | Writes a month in few letters, such as `abr. de 26`.
formatShortMonth :: Month -> String
formatShortMonth (Month text) = formatShortMonthImpl text

foreign import existsImpl :: String -> Boolean

foreign import isMomentImpl :: String -> Boolean

foreign import addDaysImpl :: Int -> String -> String

foreign import addMonthsImpl :: Int -> String -> String

foreign import positionImpl :: String -> Number

foreign import todayImpl :: Effect String

foreign import formatDayImpl :: String -> String

foreign import formatMomentImpl :: String -> String

foreign import formatMonthImpl :: String -> String

foreign import formatShortMonthImpl :: String -> String
