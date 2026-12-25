import { HOME_TEXTS } from '../../constants/home'
import type { Summary } from '../../hooks/useTransactions'
import { formatCents, formatShare } from '../../lib/format'
import { Figures } from '../shared/Figures'

/** Totals of a month. */
export function MonthSummary({ summary }: { readonly summary: Summary }) {
  return (
    <Figures
      label={HOME_TEXTS.summary}
      figures={[
        { label: HOME_TEXTS.balance, value: formatCents(summary.balanceCents) },
        { label: HOME_TEXTS.income, value: formatCents(summary.incomeCents) },
        { label: HOME_TEXTS.expense, value: formatCents(summary.expenseCents) },
        { label: HOME_TEXTS.spendingRate, value: spendingRate(summary) },
      ]}
    />
  )
}

/** Without an income there is nothing to compare the expenses with. */
function spendingRate(summary: Summary): string {
  return summary.incomeCents === 0 ? HOME_TEXTS.noIncome : formatShare(summary.spendingRateBp)
}
