import { HISTORY_TEXTS } from '../../constants/history'
import { HOME_TEXTS } from '../../constants/home'
import type { MonthHistory } from '../../hooks/useHistory'
import { formatCents, formatMonth, formatShare, formatShortMonth } from '../../lib/format'
import { LineChart } from '../shared/LineChart'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'

/** Months side by side, and the balance that they add up to. */
export function MonthsPanel({ months }: { readonly months: readonly MonthHistory[] }) {
  return (
    <>
      <Panel title={HISTORY_TEXTS.accumulated}>
        <LineChart
          label={HISTORY_TEXTS.accumulated}
          moment={HISTORY_TEXTS.month}
          format={formatCents}
          points={months.map(({ month, accumulatedCents }) => ({
            position: Date.parse(month),
            value: accumulatedCents,
            label: formatShortMonth(month),
          }))}
        />
      </Panel>
      <Panel title={HISTORY_TEXTS.months}>
        <div className={table.frame}>
          <table className={`${table.table} ${table.stacked}`}>
            <thead>
              <tr>
                <th scope="col">{HISTORY_TEXTS.month}</th>
                <th scope="col" className={table.number}>
                  {HOME_TEXTS.income}
                </th>
                <th scope="col" className={table.number}>
                  {HOME_TEXTS.expense}
                </th>
                <th scope="col" className={table.number}>
                  {HOME_TEXTS.balance}
                </th>
                <th scope="col" className={table.number}>
                  {HOME_TEXTS.spendingRate}
                </th>
              </tr>
            </thead>
            <tbody>
              {months.map(({ month, summary }) => (
                <tr key={month}>
                  <td>{formatMonth(month)}</td>
                  <td data-label={HOME_TEXTS.income} className={table.number}>
                    {formatCents(summary.incomeCents)}
                  </td>
                  <td data-label={HOME_TEXTS.expense} className={table.number}>
                    {formatCents(summary.expenseCents)}
                  </td>
                  <td data-label={HOME_TEXTS.balance} className={table.number}>
                    {formatCents(summary.balanceCents)}
                  </td>
                  <td data-label={HOME_TEXTS.spendingRate} className={table.number}>
                    {summary.incomeCents === 0
                      ? HOME_TEXTS.noIncome
                      : formatShare(summary.spendingRateBp)}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Panel>
    </>
  )
}
