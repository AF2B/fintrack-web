-- | Goals, and the money put aside for them.
module FinTrack.Server.Goals
  ( Contribution
  , Goal
  , GoalInput
  , GoalRow
  , Goals
  , GoalsSummary
  , Kind(..)
  , Status(..)
  , contribute
  , contributions
  , contributionsCodec
  , create
  , filePath
  , goals
  , goalsCodec
  , import_
  , kindCode
  , kinds
  , remove
  , removeContribution
  , statusCode
  , update
  ) where

import Prelude

import Data.Codec ((~))
import Data.Codec.Argonaut (JPropCodec, JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Maybe (Maybe)
import FinTrack.Server.Codec (enumeration, optional, required)
import FinTrack.Server.Http (Method(..), Request)
import FinTrack.Server.Http as Http
import FinTrack.Value.Calendar (Day, Month)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (ContributionId, GoalId, RequestKey)
import FinTrack.Value.Id as Id
import FinTrack.Value.Share (Share)
import FinTrack.Value.Share as Share
import Record as Record
import Web.File.File (File)
import Web.File.File as File

-- | What the money is for.
data Kind = Reserve | Purchase | Debt | Investment

derive instance Eq Kind

kinds :: Array Kind
kinds = [ Reserve, Purchase, Debt, Investment ]

-- | The code that the services use.
kindCode :: Kind -> String
kindCode = case _ of
  Reserve -> "reserva"
  Purchase -> "compra"
  Debt -> "divida"
  Investment -> "investimento"

-- | How a goal is going.
data Status = Completed | Overdue | AtRisk | Attention | InProgress

derive instance Eq Status

-- | The code that the services use.
statusCode :: Status -> String
statusCode = case _ of
  Completed -> "completed"
  Overdue -> "overdue"
  AtRisk -> "at_risk"
  Attention -> "attention"
  InProgress -> "in_progress"

type GoalRow rest =
  ( name :: String
  , kind :: Kind
  , target :: Cents
  , saved :: Cents
  , monthly :: Cents
  , deadline :: Maybe Month
  | rest
  )

-- | What a person tells about a goal.
type GoalInput = Record (GoalRow ())

type Goal = Record
  ( GoalRow
      ( id :: GoalId
      , remaining :: Cents
      , progress :: Share
      , projectedMonth :: Maybe Month -- ^ when it will be done, at this pace
      , requiredMonthly :: Cents -- ^ what the deadline asks for
      , status :: Status
      )
  )

type GoalsSummary =
  { count :: Int
  , completed :: Int
  , atRisk :: Int
  , target :: Cents
  , saved :: Cents
  , remaining :: Cents
  , monthly :: Cents
  , leftThisMonth :: Cents -- ^ what the monthly amounts still ask for
  }

type Goals = { goals :: Array Goal, summary :: GoalsSummary }

-- | Money that a person put aside.
type Contribution = { id :: ContributionId, amount :: Cents, date :: Day }

goals :: Request Goals
goals = Http.get "/goals" goalsCodec

create :: RequestKey -> GoalInput -> Request Unit
create key = Http.send Post "/goals" <<< Http.once key <<< Http.jsonBody <<< Codec.encode codec
  where
  codec = Codec.object "Goal" inputProps

-- | Changes a goal.
update
  :: GoalId
  -> Cents -- ^ what was saved when the person opened the goal: a contribution made since then is not lost
  -> GoalInput
  -> Request Unit
update id seenSaved input =
  Http.send Put (goalPath id) (Http.jsonBody (Codec.encode codec (Record.merge input { seenSaved })))
  where
  codec = Codec.object "Goal" ado
    changed <- inputOf ~ inputProps
    seen <- _.seenSaved ~ required "seen_saved_cents" Cents.codec
    in Record.merge changed { seenSaved: seen }

remove :: GoalId -> Request Unit
remove id = Http.send Delete (goalPath id) Http.noBody

-- | Puts money aside. The same identifier never counts twice.
contribute :: GoalId -> ContributionId -> Cents -> Request Unit
contribute goal id = Http.send Put (contributionPath goal id) <<< Http.jsonBody <<< Codec.encode codec
  where
  codec = Codec.object "Contribution" (required "amount_cents" Cents.codec)

contributions :: GoalId -> Request (Array Contribution)
contributions goal = Http.get (goalPath goal <> "/contributions") contributionsCodec

removeContribution :: GoalId -> ContributionId -> Request Unit
removeContribution goal id = Http.send Delete (contributionPath goal id) Http.noBody

-- | Where the spreadsheet of the goals and of the budgets is.
filePath :: String
filePath = "/goals/file"

-- | Takes goals and budgets from a spreadsheet.
import_ :: File -> Request Unit
import_ = Http.send Post filePath <<< Http.fileBody <<< File.toBlob

goalPath :: GoalId -> String
goalPath id = "/goals/" <> Id.toText id

contributionPath :: GoalId -> ContributionId -> String
contributionPath goal id = goalPath goal <> "/contributions/" <> Id.toText id

inputOf :: forall rest. Record (GoalRow rest) -> GoalInput
inputOf { name, kind, target, saved, monthly, deadline } =
  { name, kind, target, saved, monthly, deadline }

inputProps :: JPropCodec GoalInput
inputProps = ado
  name <- _.name ~ required "name" Codec.string
  kind <- _.kind ~ required "kind" kindCodec
  target <- _.target ~ required "target_cents" Cents.codec
  saved <- _.saved ~ required "saved_cents" Cents.codec
  monthly <- _.monthly ~ required "monthly_cents" Cents.codec
  deadline <- _.deadline ~ optional "deadline" Calendar.monthCodec
  in { name, kind, target, saved, monthly, deadline }

kindCodec :: JsonCodec Kind
kindCodec = enumeration "Kind" kinds kindCode

statusCodec :: JsonCodec Status
statusCodec = enumeration "Status" [ Completed, Overdue, AtRisk, Attention, InProgress ] statusCode

goalsCodec :: JsonCodec Goals
goalsCodec = Codec.object "Goals" ado
  every <- _.goals ~ required "goals" (Codec.array goalCodec)
  summary <- _.summary ~ required "summary" summaryCodec
  in { goals: every, summary }

goalCodec :: JsonCodec Goal
goalCodec = Codec.object "Goal" ado
  input <- inputOf ~ inputProps
  id <- _.id ~ required "id" Id.codec
  remaining <- _.remaining ~ required "remaining_cents" Cents.codec
  progress <- _.progress ~ required "progress_bp" Share.codec
  projectedMonth <- _.projectedMonth ~ optional "projected_month" Calendar.monthCodec
  requiredMonthly <- _.requiredMonthly ~ required "required_monthly_cents" Cents.codec
  status <- _.status ~ required "status" statusCodec
  in Record.merge input { id, remaining, progress, projectedMonth, requiredMonthly, status }

summaryCodec :: JsonCodec GoalsSummary
summaryCodec = Codec.object "Summary" ado
  count <- _.count ~ required "count" Codec.int
  completed <- _.completed ~ required "completed" Codec.int
  atRisk <- _.atRisk ~ required "at_risk" Codec.int
  target <- _.target ~ required "target_cents" Cents.codec
  saved <- _.saved ~ required "saved_cents" Cents.codec
  remaining <- _.remaining ~ required "remaining_cents" Cents.codec
  monthly <- _.monthly ~ required "monthly_cents" Cents.codec
  leftThisMonth <- _.leftThisMonth ~ required "left_this_month_cents" Cents.codec
  in { count, completed, atRisk, target, saved, remaining, monthly, leftThisMonth }

contributionsCodec :: JsonCodec (Array Contribution)
contributionsCodec = Codec.array $ Codec.object "Contribution" ado
  id <- _.id ~ required "id" Id.codec
  amount <- _.amount ~ required "amount_cents" Cents.codec
  date <- _.date ~ required "date" Calendar.dayCodec
  in { id, amount, date }
