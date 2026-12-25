import type { Category } from '../../hooks/useCategories'
import type { Spent } from '../../hooks/useTransactions'
import { formatCents, formatShare } from '../../lib/format'
import type { Bar } from './Bars'
import { categoryLabel } from './categoryLabel'

/** Turns what went to each category into bars. */
export function spendingBars(
  spending: readonly Spent[],
  categories: readonly Category[],
): readonly Bar[] {
  return spending.map((spent) => ({
    key: spent.category,
    label: categoryLabel(categories, spent.category),
    value: `${formatCents(spent.totalCents)} · ${formatShare(spent.shareBp)}`,
    shareBp: spent.shareBp,
  }))
}
