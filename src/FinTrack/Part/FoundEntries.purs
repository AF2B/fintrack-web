-- | Entries of any month, with their totals.
module FinTrack.Part.FoundEntries
  ( view
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe, maybe)
import FinTrack.Server.Categories (Category)
import FinTrack.Server.Entries (Found, Transaction)
import FinTrack.Ui.Button as Button
import FinTrack.Ui.Figures as Figures
import FinTrack.Ui.Html (css, detail, whenHtml)
import FinTrack.Ui.Names as Names
import FinTrack.Ui.Page as Page
import FinTrack.Ui.Table as Table
import FinTrack.Value.Calendar (Day)
import FinTrack.Value.Calendar as Calendar
import FinTrack.Value.Cents as Cents
import FinTrack.Value.Id as Id
import FinTrack.Words.Entries as Words
import FinTrack.Words.Fields (Field(..))
import FinTrack.Words.Fields as Fields
import FinTrack.Words.Home as Home
import Halogen.HTML as HH

view
  :: forall widget action
   . { label :: String -- ^ names the totals
     , categories :: Array Category
     , openMonth :: Maybe (Day -> action) -- ^ shows the month of an entry
     }
  -> Found
  -> HH.HTML widget action
view { label, categories, openMonth } { transactions, count, summary } = Page.together
  [ Figures.figures label
      [ { label: Home.income, value: Cents.format summary.income }
      , { label: Home.expense, value: Cents.format summary.expense }
      ]
  , Table.tall (Id.toText <<< _.id) (columns <> maybe [] actions openMonth) transactions
  , HH.p [ css "count" ] [ HH.text (Words.foundCount (Array.length transactions) count) ]
  ]
  where
  columns =
    [ Table.date (Fields.label Date) \{ date } -> [ HH.text (Calendar.formatDay date) ]
    , Table.words (Fields.label Description) \{ description, note } ->
        [ HH.text description, whenHtml (note /= "") \_ -> detail [ HH.text note ] ]
    , Table.text (Fields.label Category) \{ category } ->
        [ HH.text (Names.category categories category) ]
    , Table.number (Fields.label Amount) \entry -> [ HH.text (Names.amount entry) ]
    ]
  actions open = [ Table.actions (openButton open) ]

  openButton :: (Day -> action) -> Transaction -> Array (HH.HTML widget action)
  openButton open { description, date } =
    [ Button.view
        ( (Button.quiet Words.openMonth (open date))
            { accessible = Words.openMonthOf description (Calendar.formatDay date) }
        )
    ]
