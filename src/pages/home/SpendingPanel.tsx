import { HIGHLIGHTED_CATEGORIES, HOME_TEXTS } from '../../constants/home'
import type { Category } from '../../hooks/useCategories'
import type { Spent } from '../../hooks/useTransactions'
import { formatCents, formatShare } from '../../lib/format'
import { Bars } from '../shared/Bars'
import { categoryLabel } from '../shared/categoryLabel'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'

/** Categories that took the most money. */
export function SpendingPanel({
  spending,
  categories,
}: {
  readonly spending: readonly Spent[]
  readonly categories: readonly Category[]
}) {
  return (
    <Panel title={HOME_TEXTS.spending}>
      {spending.length === 0 ? (
        <p className={table.empty}>{HOME_TEXTS.noSpending}</p>
      ) : (
        <Bars
          bars={spending.slice(0, HIGHLIGHTED_CATEGORIES).map((spent) => ({
            key: spent.category,
            label: categoryLabel(categories, spent.category),
            value: `${formatCents(spent.totalCents)} · ${formatShare(spent.shareBp)}`,
            shareBp: spent.shareBp,
          }))}
        />
      )}
    </Panel>
  )
}
