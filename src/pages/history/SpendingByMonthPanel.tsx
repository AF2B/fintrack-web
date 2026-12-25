import { FIELD_LABELS } from '../../constants/fields'
import { HISTORY_TEXTS } from '../../constants/history'
import { HOME_TEXTS } from '../../constants/home'
import type { Category } from '../../hooks/useCategories'
import type { History } from '../../hooks/useHistory'
import { formatCents, formatShortMonth } from '../../lib/format'
import { categoryLabel } from '../shared/categoryLabel'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'

/** What each category took in each month. */
export function SpendingByMonthPanel({
  history: { months, spending },
  categories,
}: {
  readonly history: History
  readonly categories: readonly Category[]
}) {
  const columns = months.map(({ month, spending: spent }) => ({
    month,
    totals: new Map(spent.map(({ category, totalCents }) => [category, totalCents])),
  }))
  return (
    <Panel title={HISTORY_TEXTS.spendingByMonth}>
      <div className={table.frame}>
        <table className={table.table}>
          <thead>
            <tr>
              <th scope="col">{FIELD_LABELS.category}</th>
              {columns.map(({ month }) => (
                <th key={month} scope="col" className={table.number}>
                  {formatShortMonth(month)}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {spending.map(({ category }) => (
              <tr key={category}>
                <th scope="row">{categoryLabel(categories, category)}</th>
                {columns.map(({ month, totals }) => {
                  const total = totals.get(category)
                  return (
                    <td key={month} className={table.number}>
                      {total === undefined ? HOME_TEXTS.noIncome : formatCents(total)}
                    </td>
                  )
                })}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </Panel>
  )
}
