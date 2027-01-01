-- | The pages of the site and their addresses.
module FinTrack.Route
  ( Page(..)
  , fromPath
  , name
  , pages
  , path
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe)

data Page
  = Home
  | Commitments
  | Simulation
  | Accounts
  | Charts
  | Prices
  | Goals
  | History
  | Journal
  | Settings

derive instance Eq Page

-- | Every page, in the order of the menu.
pages :: Array Page
pages = [ Home, Commitments, Simulation, Accounts, Charts, Prices, Goals, History, Journal, Settings ]

path :: Page -> String
path = case _ of
  Home -> "/"
  Commitments -> "/compromissos"
  Simulation -> "/e-se"
  Accounts -> "/contas"
  Charts -> "/graficos"
  Prices -> "/precos"
  Goals -> "/metas"
  History -> "/historico"
  Journal -> "/alteracoes"
  Settings -> "/ajustes"

-- | How the menu calls a page.
name :: Page -> String
name = case _ of
  Home -> "Planilha"
  Commitments -> "Compromissos"
  Simulation -> "E se?"
  Accounts -> "Contas"
  Charts -> "Gráficos"
  Prices -> "Preços"
  Goals -> "Metas"
  History -> "Histórico"
  Journal -> "Alterações"
  Settings -> "Ajustes"

fromPath :: String -> Maybe Page
fromPath address = Array.find ((_ == address) <<< path) pages
