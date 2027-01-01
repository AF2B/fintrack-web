-- | How much a person can spend today, and the whole account behind it.
module FinTrack.Server.Allowance
  ( Allowance
  , Cause(..)
  , Income
  , Movement
  , allowance
  , allowanceCodec
  ) where

import Prelude

import Data.Codec ((~))
import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Maybe (Maybe)
import Data.Tuple (Tuple(..))
import FinTrack.Server.Codec (enumeration, optional, required)
import FinTrack.Server.Http (Request)
import FinTrack.Server.Http as Http
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents

-- | Why the money moves.
data Cause
  = Planned
  | StatementDue -- ^ the description is the name of the card
  | CardTransfer -- ^ the description is the name of the card

derive instance Eq Cause

-- | Money that comes in or goes out on one of the next days.
type Movement =
  { date :: Day
  , description :: String
  , cause :: Cause
  , change :: Cents -- ^ negative when the money goes out
  , recorded :: Boolean
  }

type Income = { description :: String, date :: Day, amount :: Cents }

type Allowance =
  { amount :: Cents
  , missing :: Cents -- ^ how far below zero the tightest day goes
  , cash :: Cents
  , reserved :: Cents
  , until :: Day
  , tightest :: Day
  , income :: Maybe Income -- ^ what the person waits for
  , late :: Array Income -- ^ what should be here, and does not count
  , movements :: Array Movement
  }

-- | Asks how much can be spent after an amount is put aside.
allowance :: Cents -> Request Allowance
allowance reserved = Http.get address allowanceCodec
  where
  address = Http.withQuery "/transactions/allowance" [ Tuple "reserved_cents" (Cents.digits reserved) ]

allowanceCodec :: JsonCodec Allowance
allowanceCodec = Codec.object "Allowance" ado
  amount <- _.amount ~ required "amount_cents" Cents.codec
  missing <- _.missing ~ required "missing_cents" Cents.codec
  cash <- _.cash ~ required "cash_cents" Cents.codec
  reserved <- _.reserved ~ required "reserved_cents" Cents.codec
  until <- _.until ~ required "until" Calendar.dayCodec
  tightest <- _.tightest ~ required "tightest_day" Calendar.dayCodec
  income <- _.income ~ optional "income" incomeCodec
  late <- _.late ~ required "late" (Codec.array incomeCodec)
  movements <- _.movements ~ required "movements" (Codec.array movementCodec)
  in { amount, missing, cash, reserved, until, tightest, income, late, movements }

incomeCodec :: JsonCodec Income
incomeCodec = Codec.object "Income" ado
  description <- _.description ~ required "description" Codec.string
  date <- _.date ~ required "date" Calendar.dayCodec
  amount <- _.amount ~ required "amount_cents" Cents.codec
  in { description, date, amount }

movementCodec :: JsonCodec Movement
movementCodec = Codec.object "Movement" ado
  date <- _.date ~ required "date" Calendar.dayCodec
  description <- _.description ~ required "description" Codec.string
  cause <- _.cause ~ required "cause" causeCodec
  change <- _.change ~ required "change_cents" Cents.codec
  recorded <- _.recorded ~ required "recorded" Codec.boolean
  in { date, description, cause, change, recorded }

causeCodec :: JsonCodec Cause
causeCodec = enumeration "Cause" [ Planned, StatementDue, CardTransfer ] case _ of
  Planned -> "entry"
  StatementDue -> "statement"
  CardTransfer -> "transfer"
