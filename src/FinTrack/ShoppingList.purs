-- | The shopping list of a person. It lives only in this browser, so that it is there when
-- | the person gets to the store.
module FinTrack.ShoppingList
  ( Kept
  , add
  , change
  , isFull
  , nobody
  , open
  , remove
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (for_)
import Data.Maybe (Maybe(..), fromMaybe)
import Effect (Effect)
import FinTrack.Server.Shared (Shared)
import FinTrack.Server.Shared as Shared
import FinTrack.Server.Shopping (Item, ShoppingList)
import FinTrack.Server.Shopping as Shopping
import FinTrack.Storage as Storage
import FinTrack.Value.Cents as Cents

-- | A list, and the e-mail of whose it is. Two people may use the same browser.
type Kept = { person :: Maybe String, list :: ShoppingList }

nobody :: Kept
nobody = { person: Nothing, list: empty }

empty :: ShoppingList
empty = { items: [], tripCost: fromMaybe Cents.zero (Cents.read usualTripCost) }

-- | Without a cost, a second store would be worth it for a single cent.
usualTripCost :: String
usualTripCost = "10,00"

-- | Brings the list of a person, unless it is already here.
open :: String -> Shared Kept -> Effect Unit
open person shared = do
  kept <- Shared.read shared
  when (kept.person /= Just person) do
    list <- Storage.load (place person) Shopping.listCodec
    Shared.write { person: Just person, list: fromMaybe empty list } shared

-- | Changes the list and keeps it. A browser that keeps nothing still shows it.
change :: (ShoppingList -> ShoppingList) -> Shared Kept -> Effect Unit
change how shared = do
  kept <- Shared.read shared
  let list = how kept.list
  Shared.write kept { list = list } shared
  for_ kept.person \person -> void (Storage.save (place person) Shopping.listCodec list)

place :: String -> String
place person = "fintrack.shopping." <> person

-- | Adds an item. The same product again only changes how much.
add :: Item -> ShoppingList -> ShoppingList
add item list = case Array.findIndex (isSame item) list.items of
  Just index -> list { items = fromMaybe list.items (Array.updateAt index item list.items) }
  Nothing -> list { items = Array.snoc list.items item }

remove :: Item -> ShoppingList -> ShoppingList
remove item list = list { items = Array.filter (not <<< isSame item) list.items }

isSame :: Item -> Item -> Boolean
isSame one other = one.description == other.description && one.unit == other.unit

-- | The services compare this many items at once.
isFull :: ShoppingList -> Boolean
isFull { items } = Array.length items >= mostItems

mostItems :: Int
mostItems = 100
