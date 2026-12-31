-- | What was bought in a coupon, item by item.
module FinTrack.Part.Coupon.Items
  ( table
  ) where

import Prelude

import Data.Array as Array
import Data.Tuple (Tuple(..), fst, snd)
import FinTrack.Server.Coupons (CouponItem)
import FinTrack.Ui.Table as Table
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Quantity as Quantity
import FinTrack.Words.Coupons as Words
import Halogen.HTML as HH

table :: forall widget action. Array CouponItem -> HH.HTML widget action
table = Table.stacked (show <<< fst) columns <<< Array.mapWithIndex Tuple
  where
  -- Two items can be equal: only the place tells them apart.
  columns =
    [ Table.words Words.item (cell _.description)
    , Table.number Words.quantity (cell \{ quantity, unit } -> Quantity.format quantity <> " " <> unit)
    , Table.number Words.unitPrice (cell (Cents.format <<< _.unitPrice))
    , Table.number Words.total (cell (Cents.format <<< _.total))
    ]
  cell write line = [ HH.text (write (snd line)) ]
