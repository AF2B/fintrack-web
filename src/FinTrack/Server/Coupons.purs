-- | Fiscal coupons: what was bought, item by item.
module FinTrack.Server.Coupons
  ( Coupon
  , CouponItem
  , Review
  , coupon
  , couponCodec
  , matchesCodec
  , readFile
  , readLink
  , remove
  , save
  ) where

import Prelude

import Control.Monad.Except (catchError)
import Data.Codec ((~))
import Data.Codec.Argonaut (JsonCodec)
import Data.Codec.Argonaut as Codec
import Data.Maybe (Maybe(..))
import Data.Tuple (Tuple(..))
import FinTrack.Server.Categories (Suggestion)
import FinTrack.Server.Categories as Categories
import FinTrack.Server.Codec (optional, required)
import FinTrack.Server.Entries (Direction(..), Transaction)
import FinTrack.Server.Entries as Entries
import FinTrack.Server.Http (Method(..), Payload, Request)
import FinTrack.Server.Http as Http
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents (Cents)
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id (CategoryId, EntryId)
import FinTrack.Value.Id as Id
import FinTrack.Value.Quantity (Quantity)
import FinTrack.Value.Quantity as Quantity
import Web.File.File (File)
import Web.File.File as File

type CouponItem =
  { description :: String
  , code :: String
  , quantity :: Quantity
  , unit :: String
  , unitPrice :: Cents
  , total :: Cents
  }

type Coupon =
  { accessKey :: String
  , store :: String
  , date :: Day
  , total :: Cents
  , items :: Array CouponItem
  }

type Matches = { recorded :: Maybe Transaction, similar :: Array Transaction }

-- | A coupon that was read, and what the sheet has about it. Nothing is recorded yet.
type Review =
  { coupon :: Coupon
  , recorded :: Maybe Transaction -- ^ the entry that has this coupon already
  , similar :: Array Transaction -- ^ entries that may be of the same purchase
  , category :: Maybe CategoryId
  }

-- | Reads the coupon of the link of a QR code.
readLink :: String -> Request Review
readLink link = review "/coupons/link" (Http.jsonBody (Codec.encode linkCodec link))
  where
  linkCodec = Codec.object "Link" (required "link" Codec.string)

-- | Reads a coupon from the page of a tax office, or from the file of an invoice.
readFile :: File -> Request Review
readFile = review "/coupons/file" <<< Http.fileBody <<< File.toBlob

review :: String -> Payload -> Request Review
review path payload = do
  found <- Http.ask Post path payload couponCodec
  matches <- Http.get (matchesPath found) matchesCodec
  suggestion <- Categories.suggest found.store `catchError` const (pure Nothing) -- it only helps
  pure
    { coupon: found
    , recorded: matches.recorded
    , similar: matches.similar
    , category: expenseCategory =<< suggestion
    }

expenseCategory :: Suggestion -> Maybe CategoryId
expenseCategory { category, direction } = case direction of
  Expense -> Just category
  Income -> Nothing

matchesPath :: Coupon -> String
matchesPath { accessKey, total, date } = Http.withQuery "/transactions/coupon-matches"
  [ Tuple "key" accessKey
  , Tuple "total_cents" (Cents.digits total)
  , Tuple "date" (Calendar.dayText date)
  ]

-- | The coupon of an entry.
coupon :: EntryId -> Request Coupon
coupon entry = Http.get (couponPath entry) couponCodec

save :: EntryId -> Coupon -> Request Unit
save entry = Http.send Put (couponPath entry) <<< Http.jsonBody <<< Codec.encode couponCodec

remove :: EntryId -> Request Unit
remove entry = Http.send Delete (couponPath entry) Http.noBody

couponPath :: EntryId -> String
couponPath entry = "/transactions/" <> Id.toText entry <> "/coupon"

matchesCodec :: JsonCodec Matches
matchesCodec = Codec.object "Matches" ado
  recorded <- _.recorded ~ optional "recorded" Entries.transactionCodec
  similar <- _.similar ~ required "similar" (Codec.array Entries.transactionCodec)
  in { recorded, similar }

couponCodec :: JsonCodec Coupon
couponCodec = Codec.object "Coupon" ado
  accessKey <- _.accessKey ~ required "access_key" Codec.string
  store <- _.store ~ required "store" Codec.string
  date <- _.date ~ required "date" Calendar.dayCodec
  total <- _.total ~ required "total_cents" Cents.codec
  items <- _.items ~ required "items" (Codec.array itemCodec)
  in { accessKey, store, date, total, items }

itemCodec :: JsonCodec CouponItem
itemCodec = Codec.object "Item" ado
  description <- _.description ~ required "description" Codec.string
  code <- _.code ~ required "code" Codec.string
  quantity <- _.quantity ~ required "quantity_e4" Quantity.codec
  unit <- _.unit ~ required "unit" Codec.string
  unitPrice <- _.unitPrice ~ required "unit_price_cents" Cents.codec
  total <- _.total ~ required "total_cents" Cents.codec
  in { description, code, quantity, unit, unitPrice, total }
