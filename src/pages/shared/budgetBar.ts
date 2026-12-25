import { BUDGET_STATUS_LABELS, BUDGET_TEXTS } from '../../constants/budgets'
import type { Budget } from '../../hooks/useBudgets'
import { formatCents, formatShare } from '../../lib/format'
import type { Bar } from './Bars'

/** Turns a budget into a bar that says how close the limit is. */
export function budgetBar(budget: Budget): Bar {
  const { category, limitCents, spentCents, usedBp, status } = budget
  const usage = BUDGET_TEXTS.usage(
    formatCents(spentCents),
    formatCents(limitCents),
    formatShare(usedBp),
  )
  return {
    key: category.id,
    label: `${category.icon} ${category.label} · ${BUDGET_STATUS_LABELS[status]}`,
    value: usage,
    shareBp: usedBp,
    isOver: status === 'over',
  }
}
