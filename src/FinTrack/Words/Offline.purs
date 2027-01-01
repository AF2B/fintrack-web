-- | Words about the site without a network.
module FinTrack.Words.Offline
  ( discard
  , discardQuestion
  , discardTitle
  , edit
  , explanation
  , notice
  , refusedFields
  , sendNow
  , situation
  , title
  , willSend
  ) where

import Prelude

notice :: String
notice = "Sem internet. Dá para lançar: o FinTrack guarda neste aparelho e envia quando a rede voltar. O resto da tela pode estar desatualizado."

title :: String
title = "Esperando para enviar"

explanation :: String
explanation = "Estes lançamentos estão só neste aparelho e ainda não entram nos totais."

sendNow :: String
sendNow = "Enviar agora"

situation :: String
situation = "Situação"

willSend :: String
willSend = "Vai ser enviado quando a rede voltar."

refusedFields :: String
refusedFields = "Recusado: algum campo deixou de valer. Edite e salve para ver qual."

edit :: String
edit = "Editar lançamento guardado"

discard :: String
discard = "Descartar"

discardTitle :: String
discardTitle = "Descartar lançamento"

discardQuestion :: String -> String
discardQuestion entry = "Descartar " <> entry <> "? Ele está só neste aparelho e não volta."
