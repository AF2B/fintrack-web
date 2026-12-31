-- | In which order the entries are listed.
module FinTrack.Page.Home.Order
  ( Order(..)
  , apply
  , code
  , every
  , label
  , ofCode
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe)
import Data.Ordering (invert)
import FinTrack.Server.Entries (Transaction)

data Order
  = Oldest
  | Newest
  | Largest

derive instance Eq Order

every :: Array Order
every = [ Oldest, Newest, Largest ]

code :: Order -> String
code = case _ of
  Oldest -> "oldest"
  Newest -> "newest"
  Largest -> "largest"

label :: Order -> String
label = case _ of
  Oldest -> "Data"
  Newest -> "Mais recentes"
  Largest -> "Maior valor"

ofCode :: String -> Maybe Order
ofCode chosen = Array.find ((_ == chosen) <<< code) every

-- | Puts the entries in an order. The services list the oldest first.
apply :: Order -> Array Transaction -> Array Transaction
apply = case _ of
  Oldest -> identity
  Newest -> Array.sortBy \one other -> invert (comparing _.date one other)
  Largest -> Array.sortBy \one other -> invert (comparing _.amount one other)
