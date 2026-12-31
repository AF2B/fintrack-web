-- | Tables, described by their columns. On a phone each line becomes a block, with the
-- | title of the column beside each value.
module FinTrack.Ui.Table
  ( Column
  , Label
  , Look
  , actions
  , controlled
  , custom
  , date
  , heading
  , labelled
  , muted
  , number
  , plain
  , scrolling
  , stacked
  , tall
  , text
  , view
  , words
  ) where

import Prelude

import Data.Array as Array
import Data.Tuple (Tuple(..))
import FinTrack.Ui.Html (classes, css)
import FinTrack.Words.Entries as Words
import Halogen.HTML as HH
import Halogen.HTML.Elements.Keyed as HK
import Halogen.HTML.Properties as HP

-- | When a phone shows the title of a column beside its value.
data Label
  = WhenNotFirst -- ^ the first value names the line, and is clear by itself
  | Always
  | Never

-- | How to draw one value of each line.
type Column line html =
  { title :: String
  , head :: Array html -- ^ what the title is drawn as
  , class :: String
  , isTitleAligned :: Boolean -- ^ whether the title is on the same side as the values
  , isHeading :: Boolean -- ^ whether the value names the line
  , label :: Label
  , cell :: line -> Array html
  }

custom
  :: forall line widget action
   . String -- ^ classes of its cells
  -> String
  -> (line -> Array (HH.HTML widget action))
  -> Column line (HH.HTML widget action)
custom class_ title cell = (controlled class_ [ HH.text title ] cell) { title = title }

-- | A column with a control in the place of its title.
controlled :: forall line html. String -> Array html -> (line -> Array html) -> Column line html
controlled class_ head cell =
  { title: ""
  , head
  , class: class_
  , isTitleAligned: false
  , isHeading: false
  , label: WhenNotFirst
  , cell
  }

-- | A column with a title, given how to draw a value of a line.
type Drawn line html = String -> (line -> Array html) -> Column line html

-- | A value of a few words, which never breaks.
text :: forall line widget action. Drawn line (HH.HTML widget action)
text = custom ""

-- | A text that a person wrote, of any size.
words :: forall line widget action. Drawn line (HH.HTML widget action)
words = custom "table-words"

number :: forall line widget action. Drawn line (HH.HTML widget action)
number title cell = (custom "table-number" title cell) { isTitleAligned = true }

date :: forall line widget action. Drawn line (HH.HTML widget action)
date = custom "table-date"

muted :: forall line widget action. Drawn line (HH.HTML widget action)
muted = custom "table-muted"

-- | The value that names the line.
heading :: forall line widget action. Drawn line (HH.HTML widget action)
heading title cell = (custom "" title cell) { isHeading = true }

-- | What a person does with a line.
actions
  :: forall line widget action
   . (line -> Array (HH.HTML widget action))
  -> Column line (HH.HTML widget action)
actions cell = (custom "table-actions" Words.actions cell) { isTitleAligned = true, label = Never }

-- | Shows the title of a column on a phone too, even when it is the first one.
labelled :: forall line html. Column line html -> Column line html
labelled = _ { label = Always }

-- | A table whose lines become blocks on a phone.
stacked
  :: forall line widget action
   . (line -> String) -- ^ what tells one line from another
  -> Array (Column line (HH.HTML widget action))
  -> Array line
  -> HH.HTML widget action
stacked keyOf = view $ (plain keyOf) { table = [ "table", "table-stacked" ] }

-- | A table that scrolls sideways when it does not fit.
scrolling
  :: forall line widget action
   . (line -> String)
  -> Array (Column line (HH.HTML widget action))
  -> Array line
  -> HH.HTML widget action
scrolling keyOf = view (plain keyOf)

-- | A long table, which scrolls by itself under its titles.
tall
  :: forall line widget action
   . (line -> String)
  -> Array (Column line (HH.HTML widget action))
  -> Array line
  -> HH.HTML widget action
tall keyOf = view $ (plain keyOf) { frame = [ "table-frame", "table-tall" ] }

-- | How a table looks, besides its columns.
type Look line =
  { keyOf :: line -> String -- ^ what tells one line from another
  , frame :: Array String -- ^ classes of what is around the table
  , table :: Array String -- ^ classes of the table
  , line :: line -> Array String -- ^ classes of each line
  }

plain :: forall line. (line -> String) -> Look line
plain keyOf = { keyOf, frame: [ "table-frame" ], table: [ "table" ], line: const [] }

view
  :: forall line widget action
   . Look line
  -> Array (Column line (HH.HTML widget action))
  -> Array line
  -> HH.HTML widget action
view { keyOf, frame, table, line: classesOf } columns lines = HH.div [ classes frame ]
  [ HH.table [ classes table ]
      [ HH.thead_ [ HH.tr_ (map title columns) ]
      , HK.tbody_ (map row lines)
      ]
  ]
  where
  title column = HH.th
    ( [ HP.scope HP.ScopeCol ]
        <> if column.isTitleAligned then [ css column.class ] else []
    )
    column.head
  row line = Tuple (keyOf line) $ HH.tr (whenAny (classesOf line))
    (Array.mapWithIndex (cellOf line) columns)
  whenAny names = if Array.null names then [] else [ classes names ]
  cellOf line index column
    | column.isHeading = HH.th ([ HP.scope HP.ScopeRow ] <> look index column) (column.cell line)
    | otherwise = HH.td (look index column) (column.cell line)

look
  :: forall line html row action
   . Int
  -> Column line html
  -> Array (HP.IProp (class :: String | row) action)
look index column = styled <> titled
  where
  styled = if column.class == "" then [] else [ css column.class ]
  titled = if isTitled then [ HP.attr (HH.AttrName "data-label") column.title ] else []
  isTitled = case column.label of
    WhenNotFirst -> index > 0
    Always -> true
    Never -> false
