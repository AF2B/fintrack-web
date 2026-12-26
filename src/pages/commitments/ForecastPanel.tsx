import { FORECAST_TEXTS } from '../../constants/forecast'
import { HOME_TEXTS } from '../../constants/home'
import { type ForecastMonth, useForecast } from '../../hooks/useForecast'
import { formatCents, formatMonth } from '../../lib/format'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'
import styles from './ForecastPanel.module.css'

/** Balance that each of the next months ends with, from what is already known. */
export function ForecastPanel() {
  const forecast = useForecast()
  return (
    <Panel title={FORECAST_TEXTS.title}>
      <p className={styles.explanation}>{FORECAST_TEXTS.explanation}</p>
      <Loaded remote={forecast}>{(months) => <ForecastTable months={months} />}</Loaded>
    </Panel>
  )
}

function ForecastTable({ months }: { readonly months: readonly ForecastMonth[] }) {
  return (
    <div className={table.frame}>
      <table className={`${table.table} ${table.stacked}`}>
        <thead>
          <tr>
            <th scope="col">{FORECAST_TEXTS.month}</th>
            {/* First, so that a phone shows it without scrolling. */}
            <th scope="col" className={table.number}>
              {FORECAST_TEXTS.final}
            </th>
            <th scope="col" className={table.number}>
              {HOME_TEXTS.income}
            </th>
            <th scope="col" className={table.number}>
              {HOME_TEXTS.expense}
            </th>
          </tr>
        </thead>
        <tbody>
          {months.map(({ month, summary, accumulatedCents }) => (
            <tr key={month}>
              <th scope="row">{formatMonth(month)}</th>
              <td data-label={FORECAST_TEXTS.final} className={table.number}>
                {formatCents(accumulatedCents)}
              </td>
              <td data-label={HOME_TEXTS.income} className={table.number}>
                {formatCents(summary.incomeCents)}
              </td>
              <td data-label={HOME_TEXTS.expense} className={table.number}>
                {formatCents(summary.expenseCents)}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}
