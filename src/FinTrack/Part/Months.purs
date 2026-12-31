-- | The choice of a month, beside the title of the pages that show only one.
module FinTrack.Part.Months
  ( chosen
  , picker
  ) where

import Prelude

import Data.Foldable (for_)
import FinTrack.Env (AppM, Selection)
import FinTrack.Env as Env
import FinTrack.Ui.Page as Page
import FinTrack.Value.Calendar as Calendar
import FinTrack.Words.Home as Words
import Halogen as H
import Halogen.HTML as HH

picker :: forall widget action. (String -> action) -> Selection -> HH.HTML widget action
picker choose { month, months } = Page.picker
  { id: "picker-month"
  , label: Words.month
  , chosen: Calendar.monthText month
  , options: map option months
  , choose
  }
  where
  option known = { value: Calendar.monthText known, label: Calendar.formatMonth known }

-- | Shows the month of an option of the picker.
chosen :: forall state action slots output. String -> H.HalogenM state action slots output AppM Unit
chosen code = for_ (Calendar.readMonth code) (H.lift <<< Env.chooseMonth)
