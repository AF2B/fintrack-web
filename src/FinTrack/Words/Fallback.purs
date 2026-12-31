-- | Words about an address that does not exist.
module FinTrack.Words.Fallback
  ( backHome
  , notFoundDescription
  , notFoundTitle
  ) where

notFoundTitle :: String
notFoundTitle = "Página não encontrada"

notFoundDescription :: String
notFoundDescription = "O endereço não existe ou mudou."

backHome :: String
backHome = "Voltar ao início"
