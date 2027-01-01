-- | What a failure means to a person, and what they can do about it.
module FinTrack.Words.Failures
  ( explain
  ) where

import Prelude

import Data.Array (elem, null)
import Data.Maybe (maybe)
import FinTrack.Server.Failure (Failure(..), Refusal)
import FinTrack.Words.Receipts as Receipts
import FinTrack.Words.Remote as Remote

-- | Says what went wrong.
explain :: Failure -> String
explain = case _ of
  Refused refusal -> explainRefusal refusal
  Unreachable -> Remote.unknownError
  Unreadable -> Remote.unknownError
  ChangedFile -> Remote.changedFile

explainRefusal :: Refusal -> String
explainRefusal refusal
  | not (null refusal.lines) = Remote.refusedFile
  | receiptField `elem` refusal.fields = Receipts.refused
  | otherwise = maybe Remote.unknownError explainCode refusal.code

-- | The services name the file of a receipt as if it were a field.
receiptField :: String
receiptField = "receipt"

explainCode :: String -> String
explainCode = case _ of
  "unauthenticated" -> "Sua sessão terminou. Recarregue a página para entrar de novo."
  "cross_origin" -> "O pedido veio de outro site e foi recusado."
  "unknown_host" -> "Neste computador, abra o FinTrack por localhost."
  "not_found" -> "O item não existe mais. Recarregue a página."
  "invalid_request" -> "O pedido não foi entendido. Recarregue a página."
  "invalid_value" -> "Confira os campos marcados."
  "month_empty" -> "O mês não tem lançamentos."
  "month_closed" -> "O mês está fechado. Reabra o mês para mudar."
  "duplicate" -> "Já existe um item igual."
  "already_sent" -> "O envio anterior já tinha sido gravado, com outros dados. Feche e confira antes de enviar de novo."
  "nothing_to_copy" -> "Nenhum mês anterior tem um limite que falte neste."
  "changed_since" -> "Uma ação mais nova mexeu nos mesmos lançamentos. Desfaça primeiro a mais nova."
  "goal_changed" -> "O valor guardado mudou depois que você abriu a meta. Feche e abra de novo."
  "plan_changed" -> "O parcelamento mudou depois que você abriu esta tela. Feche e confira."
  "nothing_ahead" -> "Não há parcela futura neste parcelamento."
  "unreadable_backup" -> "O arquivo não é um backup do FinTrack."
  "receipts_full" -> "Os comprovantes já ocupam os 20 MB que cabem no backup. Remova algum para enviar outro."
  "invalid_coupon_link" -> "O link não é o de um cupom fiscal. Confira se ele foi copiado inteiro."
  "unreadable_coupon" -> "O arquivo não tem um cupom fiscal completo. Prefira o XML da nota."
  "tax_office_unavailable" -> "O site da Sefaz não mostrou o cupom. Em alguns estados ele pede uma confirmação: abra o link no computador, salve a página e envie o arquivo."
  "too_large" -> "O arquivo é grande demais."
  "goal_completed" -> "A meta já chegou ao alvo."
  "ledger_unavailable" -> "Os lançamentos não puderam ser lidos agora. Tente de novo."
  "service_unavailable" -> "Um dos serviços não respondeu. Tente de novo em instantes."
  "unavailable" -> "O serviço está ocupado. Tente de novo em instantes."
  _ -> Remote.unknownError
