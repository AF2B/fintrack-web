-- | Identifiers that the services give.
module FinTrack.Value.Id
  ( AccountId
  , AnAccount
  , AnArchive
  , AnAction
  , ACategory
  , AContribution
  , AGoal
  , APlan
  , ARecurring
  , ARequest
  , ATransfer
  , AnEntry
  , ActionId
  , ArchiveId
  , CategoryId
  , ContributionId
  , EntryId
  , GoalId
  , Id
  , PlanId
  , RecurringId
  , RequestKey
  , TransferId
  , codec
  , fresh
  , fromText
  , toText
  ) where

import Prelude

import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Profunctor (dimap)
import Effect (Effect)

-- | An identifier of one kind of thing: the one of an account never takes the place of
-- | the one of a category.
newtype Id :: Type -> Type
newtype Id kind = Id String

type role Id nominal

derive newtype instance Eq (Id kind)
derive newtype instance Ord (Id kind)
derive newtype instance Show (Id kind)

-- What an identifier may name. These types have no values.
data AnAccount
data AnArchive
data AnAction
data ACategory
data AContribution
data AnEntry
data AGoal
data APlan
data ARecurring
data ARequest
data ATransfer

type AccountId = Id AnAccount
type ActionId = Id AnAction
type ArchiveId = Id AnArchive
type CategoryId = Id ACategory
type ContributionId = Id AContribution
type EntryId = Id AnEntry
type GoalId = Id AGoal
type PlanId = Id APlan
type RecurringId = Id ARecurring
type TransferId = Id ATransfer

-- | Names a request: the services record once what arrives twice with the same key.
type RequestKey = Id ARequest

codec :: forall kind. JsonCodec (Id kind)
codec = dimap toText fromText Codec.string

-- | The identifier as an address or a field holds it.
toText :: forall kind. Id kind -> String
toText (Id text) = text

-- | Takes an identifier back from an address or from a field.
fromText :: forall kind. String -> Id kind
fromText = Id

-- | An identifier that nothing else has. It names a request, so that sending it twice
-- | records it once.
fresh :: forall kind. Effect (Id kind)
fresh = Id <$> freshImpl

foreign import freshImpl :: Effect String
