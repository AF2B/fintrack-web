-- | What is different in an entry, in words.
module FinTrack.Page.Journal.Differences
  ( Known
  , sentence
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), maybe)
import Data.String as String
import FinTrack.Server.Accounts (Account)
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Entries (Entry)
import FinTrack.Server.Journal (Difference)
import FinTrack.Ui.Names as Names
import FinTrack.Value.Calendar as Calendar
import FinTrack.Words.Accounts as Accounts
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Journal as Words

-- | What gives names to the codes of an entry.
type Known = { categories :: Array Category, accounts :: Array Account }

-- | Says what happened to an entry.
sentence :: Known -> Difference -> String
sentence known { before, after } = case before, after of
  Just old, Just new -> describe old <> ": " <> String.joinWith "; " (turns known old new)
  Nothing, Just new -> Words.created (describe new)
  Just old, Nothing -> Words.removed (describe old)
  Nothing, Nothing -> ""

describe :: Entry -> String
describe entry =
  entry.description <> ", " <> Calendar.formatDay entry.date <> ", " <> Names.amount entry

-- | Each field that is not the same.
turns :: Known -> Entry -> Entry -> Array String
turns { categories, accounts } old new = Array.concat
  [ turned Description _.description
  , turned Amount Names.amount
  , turned Date (Calendar.formatDay <<< _.date)
  , turned Category (Names.category categories <<< _.category)
  , turned Account (maybe Accounts.none (Names.account accounts) <<< _.account)
  , turned Note _.note
  ]
  where
  turned field read
    | read old == read new = []
    | otherwise = [ Words.turned (Fields.label field) (read old) (read new) ]
