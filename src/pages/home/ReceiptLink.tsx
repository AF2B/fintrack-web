import { RECEIPT_TEXTS } from '../../constants/receipts'
import { receiptUrl } from '../../hooks/useReceipt'
import type { Transaction } from '../../hooks/useTransactions'

/** Opens the file that proves an entry, in another tab. */
export function ReceiptLink({ transaction }: { readonly transaction: Transaction }) {
  return (
    <a
      href={receiptUrl(transaction.id)}
      target="_blank"
      rel="noreferrer"
      aria-label={RECEIPT_TEXTS.viewOf(transaction.description)}
    >
      {RECEIPT_TEXTS.view}
    </a>
  )
}
