import { SIMULATION_TEXTS } from '../../constants/simulation'
import type { Change } from '../../hooks/useSimulation'
import { formatCents, formatDate, formatMonth } from '../../lib/format'

/** Says what a change does. */
export function describeChange(change: Change): string {
  const amount = formatCents(change.amountCents)
  switch (change.kind) {
    case 'purchase':
      return SIMULATION_TEXTS.purchase(amount, change.installments, formatDate(change.date))
    case 'monthly':
      return SIMULATION_TEXTS.monthly(
        change.direction === 'saida' ? `-${amount}` : `+${amount}`,
        formatMonth(change.from),
        change.until === undefined ? undefined : formatMonth(change.until),
      )
    case 'recurring':
      return change.amountCents === 0
        ? SIMULATION_TEXTS.recurringEnded(formatMonth(change.from))
        : SIMULATION_TEXTS.recurringChanged(amount, formatMonth(change.from))
    case 'settlement':
      return SIMULATION_TEXTS.settlement(amount)
    default:
      return change satisfies never
  }
}
