-- | Words about tax coupons.
module FinTrack.Words.Coupons
  ( aim
  , camera
  , cameraFailed
  , closeCamera
  , entryOption
  , fileNote
  , item
  , items
  , itemsLeft
  , newEntry
  , noCamera
  , note
  , openCamera
  , openLink
  , quantity
  , read
  , reading
  , recorded
  , remove
  , removeQuestion
  , save
  , similarNote
  , summary
  , title
  , titleOf
  , total
  , unitPrice
  , view
  , viewOf
  ) where

import Prelude

import Data.Array (filter)
import Data.String (joinWith)

title :: String
title = "Cupom fiscal"

note :: String
note = "Leia o QR code do cupom para guardar cada item da compra e acompanhar os preços."

openCamera :: String
openCamera = "Abrir câmera"

closeCamera :: String
closeCamera = "Fechar câmera"

camera :: String
camera = "Imagem da câmera"

aim :: String
aim = "Aponte para o QR code do cupom."

cameraFailed :: String
cameraFailed = "A câmera não abriu. Permita o uso dela no navegador, ou cole o link."

noCamera :: String
noCamera = "Este navegador não lê QR code. Use a câmera do celular, copie o link que ela mostra e cole aqui."

read :: String
read = "Ler link"

reading :: String
reading = "Lendo…"

openLink :: String
openLink = "Abrir o link em outra aba"

fileNote :: String
fileNote = "Ou envie a página do cupom salva no computador (HTML), ou o XML da nota."

titleOf :: String -> String
titleOf store = "Cupom de " <> store

summary :: String -> String -> String
summary date totalAmount = date <> " · " <> totalAmount

recorded :: String -> String -> String
recorded description date = "Este cupom já está em “" <> description <> "”, de " <> date <> "."

similarNote :: String
similarNote = "Achamos um gasto igual na planilha. Os itens vão para ele, sem contar duas vezes."

newEntry :: String
newEntry = "Criar um novo"

entryOption :: String -> String -> String -> String
entryOption description date account = joinWith " · " (filter (_ /= "") [ description, date, account ])

itemsLeft :: String
itemsLeft = "O gasto já está na planilha. Faltam só os itens: tente de novo."

save :: String
save = "Guardar cupom"

items :: Int -> String
items count
  | count == 1 = "Ver o item"
  | otherwise = "Ver os " <> show count <> " itens"

view :: String
view = "Ver itens"

viewOf :: String -> String
viewOf description = "Ver itens de " <> description

item :: String
item = "Item"

quantity :: String
quantity = "Quantidade"

unitPrice :: String
unitPrice = "Preço"

total :: String
total = "Total"

remove :: String
remove = "Remover cupom"

removeQuestion :: String
removeQuestion = "Remover os itens deste lançamento? O valor continua na planilha. Não dá para desfazer."
