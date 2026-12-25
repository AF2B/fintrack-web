import type { Transaction } from '../../hooks/useTransactions'
import { formatCents, formatDate } from '../../lib/format'

/** Tells an entry from the others with the same description. */
export function identify({ description, date, amountCents }: Transaction): string {
  return `${description}, ${formatDate(date)}, ${formatCents(amountCents)}`
}
