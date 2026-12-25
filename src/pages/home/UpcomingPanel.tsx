import { FIELD_LABELS } from '../../constants/fields'
import { FORECAST_TEXTS } from '../../constants/forecast'
import { type UpcomingExpense, useUpcoming } from '../../hooks/useForecast'
import { formatCents, formatDate } from '../../lib/format'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'
import styles from './UpcomingPanel.module.css'

/** Expenses of the next days. Silent when there is none. */
export function UpcomingPanel() {
  const upcoming = useUpcoming()
  if (upcoming.status === 'success' && upcoming.data.expenses.length === 0) {
    return null
  }
  return (
    <Panel title={FORECAST_TEXTS.upcoming}>
      <Loaded remote={upcoming}>
        {({ days, expenses }) => (
          <>
            <p className={styles.explanation}>{FORECAST_TEXTS.upcomingExplanation(days)}</p>
            <UpcomingTable expenses={expenses} />
          </>
        )}
      </Loaded>
    </Panel>
  )
}

function UpcomingTable({ expenses }: { readonly expenses: readonly UpcomingExpense[] }) {
  return (
    <div className={table.frame}>
      <table className={table.table}>
        <thead>
          <tr>
            <th scope="col">{FIELD_LABELS.date}</th>
            <th scope="col">{FIELD_LABELS.description}</th>
            <th scope="col" className={table.number}>
              {FIELD_LABELS.amount_cents}
            </th>
          </tr>
        </thead>
        <tbody>
          {expenses.map(({ description, date, amountCents, isRecorded }, index) => (
            // Two expenses can be equal, and no line keeps anything.
            // oxlint-disable-next-line react/no-array-index-key
            <tr key={`${date} ${description} ${index}`}>
              <td className={table.date}>{formatDate(date)}</td>
              <td>
                {description}
                {!isRecorded && <span className={table.detail}>{FORECAST_TEXTS.notRecorded}</span>}
              </td>
              <td className={table.number}>{formatCents(amountCents)}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}
