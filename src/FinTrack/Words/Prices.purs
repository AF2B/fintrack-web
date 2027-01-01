-- | Words about the prices that a person paid.
module FinTrack.Words.Prices
  ( before
  , change
  , cheapest
  , empty
  , explanation
  , fewProducts
  , first
  , heaviest
  , inflation
  , latest
  , noOfficial
  , now
  , officialChange
  , officialCost
  , product
  , products
  , times
  , title
  , unknown
  , weight
  , yourChange
  ) where

import Prelude

title :: String
title = "Preços"

inflation :: String
inflation = "Sua inflação"

explanation :: Int -> String
explanation count = "A mesma cesta, com os " <> show count
  <> " produtos que você comprou de novo nos últimos 12 meses."

-- | A number that comes from almost nothing would be wrong more often than right.
fewProducts :: { count :: Int, needed :: Int, days :: Int } -> String
fewProducts { count, needed, days } =
  "Ainda não dá para calcular. Faltam compras repetidas: " <> show count <> " de " <> show needed
    <> " produtos comprados de novo depois de pelo menos "
    <> show days
    <> " dias."

yourChange :: String
yourChange = "Sua variação"

officialChange :: String
officialChange = "IPCA no mesmo período"

unknown :: String
unknown = "—"

officialCost :: String -> String -> String
officialCost amount month = "Pelo IPCA, contado até " <> month <> ", ela custaria " <> amount <> "."

noOfficial :: String
noOfficial = "O IPCA não está disponível agora."

heaviest :: String
heaviest = "O que mais pesou"

weight :: String
weight = "Peso na cesta"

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
