-- | Words about the shopping list.
module FinTrack.Words.Shopping
  ( add
  , addProduct
  , bestPlan
  , changeTripCost
  , clear
  , cost
  , explanation
  , missing
  , otherPlan
  , remove
  , store
  , title
  , total
  , tripCost
  , tripCostNote
  , unknown
  ) where

import Prelude

import Data.String (joinWith)

title :: String
title = "Lista de compras"

explanation :: String
explanation = "Monte a lista e veja em qual loja ela saiu mais barata nas suas últimas compras."

add :: String
add = "Adicionar item"

-- | The button of a product in the table of prices.
addProduct :: String
addProduct = "Pôr na lista"

remove :: String
remove = "Tirar"

clear :: String
clear = "Limpar a lista"

store :: String
store = "Loja"

cost :: String
cost = "Total"

bestPlan :: Array String -> String -> String
bestPlan stores amount = "Mais barato em " <> named stores <> ": " <> amount

-- | What the amount is made of.
total :: String -> String -> Int -> String
total goods trips count = goods <> " de produtos e " <> trips <> " de "
  <> (if count == 1 then "uma ida." else show count <> " idas.")

otherPlan :: Array String -> String -> String
otherPlan stores amount = "Indo só a " <> named stores <> ", sai por " <> amount <> "."

missing :: Array String -> String
missing items = "Nessas compras não tinha: " <> joinWith ", " items <> "."

unknown :: Array String -> String
unknown items = "Sem preço nos últimos 12 meses: " <> joinWith ", " items <> "."

tripCost :: String -> String
tripCost amount = "Custo de cada ida: " <> amount <> "."

changeTripCost :: String
changeTripCost = "Mudar o custo"

tripCostNote :: String
tripCostNote = "Combustível, ônibus ou o seu tempo. Uma segunda loja só vale se pagar esse valor."

-- | There are two of them at most.
named :: Array String -> String
named = joinWith " e "
