-- | Words about the prices that a person paid.
module FinTrack.Words.Prices
  ( basket
  , before
  , change
  , cheapest
  , empty
  , explanation
  , first
  , latest
  , noBasket
  , now
  , product
  , products
  , times
  , title
  ) where

import Prelude

title :: String
title = "Preços"

basket :: String
basket = "Sua inflação"

explanation :: Int -> String
explanation count = "A mesma cesta, com " <> counted <> " que você comprou em dias diferentes nos últimos 12 meses."
  where
  counted = if count == 1 then "o produto" else "os " <> show count <> " produtos"

change :: String
change = "Variação"

before :: String
before = "Custava"

now :: String
now = "Custa hoje"

products :: String
products = "Produtos"

product :: String
product = "Produto"

times :: String
times = "Compras"

first :: String
first = "Primeiro preço"

latest :: String
latest = "Último preço"

cheapest :: String
cheapest = "Mais barato em"

empty :: String
empty = "Nenhum cupom ainda. Leia o QR code de uma compra para começar."

noBasket :: String
noBasket = "Leia o cupom de outra compra: a comparação começa quando um produto se repete."
