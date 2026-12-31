-- | Words about values that come from the services.
module FinTrack.Words.Remote
  ( changedFile
  , loading
  , refusedFile
  , refusedLine
  , refusedLines
  , requestId
  , retry
  , unknownError
  ) where

import Prelude

import Data.Array (filter)
import Data.String (joinWith)

loading :: String
loading = "Carregando…"

retry :: String
retry = "Tentar de novo"

requestId :: String
requestId = "Código do atendimento:"

refusedFile :: String
refusedFile = "O arquivo tem problemas, e nada foi gravado."

changedFile :: String
changedFile = "O arquivo mudou depois de escolhido. Escolha o arquivo de novo."

refusedLines :: String
refusedLines = "Corrija e envie de novo:"

refusedLine :: String -> Int -> String -> String
refusedLine source line column = joinWith " · " (filter (_ /= "") [ source, place, column ])
  where
  place = if line == 0 then "" else "linha " <> show line

unknownError :: String
unknownError = "Não foi possível falar com o servidor. Tente de novo."
