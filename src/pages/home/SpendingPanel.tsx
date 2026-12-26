import { HIGHLIGHTED_CATEGORIES, HOME_TEXTS } from '../../constants/home'
import type { Category } from '../../hooks/useCategories'
import type { Spent } from '../../hooks/useTransactions'
import { Bars } from '../shared/Bars'
import { Panel } from '../shared/Panel'
import { spendingBars } from '../shared/spendingBars'
import table from '../shared/Table.module.css'

/**
 * Categories that took the most money.
 *
 * @param props.onChoose - shows the entries of a category
 */
export function SpendingPanel({
  spending,
  categories,
  onChoose,
}: {
  readonly spending: readonly Spent[]
  readonly categories: readonly Category[]
  readonly onChoose: (category: string) => void
}) {
  return (
    <Panel title={HOME_TEXTS.spending}>
      {spending.length === 0 ? (
        <p className={table.empty}>{HOME_TEXTS.noSpending}</p>
      ) : (
        <Bars
          bars={spendingBars(spending.slice(0, HIGHLIGHTED_CATEGORIES), categories)}
          onChoose={onChoose}
        />
      )}
    </Panel>
  )
}
