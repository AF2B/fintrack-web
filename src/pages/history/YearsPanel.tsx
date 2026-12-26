import { HISTORY_TEXTS } from '../../constants/history'
import { HOME_TEXTS } from '../../constants/home'
import type { YearHistory } from '../../hooks/useHistory'
import { formatCents } from '../../lib/format'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'

/** Years side by side, with the monthly averages: a year may be incomplete. */
export function YearsPanel({ years }: { readonly years: readonly YearHistory[] }) {
  return (
    <Panel title={HISTORY_TEXTS.years}>
      <div className={table.frame}>
        <table className={`${table.table} ${table.stacked}`}>
          <thead>
            <tr>
              <th scope="col">{HISTORY_TEXTS.year}</th>
              {[
                HISTORY_TEXTS.monthCount,
                HOME_TEXTS.income,
                HOME_TEXTS.expense,
                HOME_TEXTS.balance,
                HISTORY_TEXTS.monthlyIncome,
                HISTORY_TEXTS.monthlyExpense,
              ].map((title) => (
                <th key={title} scope="col" className={table.number}>
                  {title}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {years.map(({ year, monthCount, summary, monthlyIncomeCents, monthlyExpenseCents }) => (
              <tr key={year}>
                <th scope="row">{year}</th>
                <td data-label={HISTORY_TEXTS.monthCount} className={table.number}>
                  {monthCount}
                </td>
                <td data-label={HOME_TEXTS.income} className={table.number}>
                  {formatCents(summary.incomeCents)}
                </td>
                <td data-label={HOME_TEXTS.expense} className={table.number}>
                  {formatCents(summary.expenseCents)}
                </td>
                <td data-label={HOME_TEXTS.balance} className={table.number}>
                  {formatCents(summary.balanceCents)}
                </td>
                <td data-label={HISTORY_TEXTS.monthlyIncome} className={table.number}>
                  {formatCents(monthlyIncomeCents)}
                </td>
                <td data-label={HISTORY_TEXTS.monthlyExpense} className={table.number}>
                  {formatCents(monthlyExpenseCents)}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </Panel>
  )
}
