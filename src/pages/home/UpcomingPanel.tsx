import { Link } from '@tanstack/react-router'

import { FIELD_LABELS } from '../../constants/fields'
import { FORECAST_TEXTS } from '../../constants/forecast'
import { PATHS } from '../../constants/paths'
import { type Upcoming, useUpcoming } from '../../hooks/useForecast'
import { formatCents, formatDate } from '../../lib/format'
import { AccountDetail } from '../shared/AccountDetail'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'
import styles from './UpcomingPanel.module.css'

/** What there is to pay in the next days. Silent when there is nothing. */
export function UpcomingPanel() {
  const upcoming = useUpcoming()
  if (upcoming.status === 'success' && toLines(upcoming.data).length === 0) {
    return null
  }
  return (
    <Panel title={FORECAST_TEXTS.upcoming}>
      <Loaded remote={upcoming}>
        {(data) => (
          <>
            <p className={styles.explanation}>{FORECAST_TEXTS.upcomingExplanation(data.days)}</p>
            <UpcomingTable lines={toLines(data)} />
          </>
        )}
      </Loaded>
    </Panel>
  )
}

/** Anything that has a day to be paid. */
type Line = {
  readonly key: string
  readonly date: string
  readonly amountCents: number
  readonly description: string
  /** Where the money comes from. Empty for a statement, which names its card. */
  readonly account: string
  /** The person pays it in the page of accounts. */
  readonly isStatement: boolean
  readonly isOverdue: boolean
  readonly isRecorded: boolean
}

function UpcomingTable({ lines }: { readonly lines: readonly Line[] }) {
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
          {lines.map(
            ({
              key,
              date,
              amountCents,
              description,
              account,
              isStatement,
              isOverdue,
              isRecorded,
            }) => (
              <tr key={key}>
                <td className={table.date}>{formatDate(date)}</td>
                <td className={table.words}>
                  {isStatement ? <Link to={PATHS.accounts}>{description}</Link> : description}
                  <AccountDetail id={account} />
                  {isOverdue && (
                    <span className={`${table.detail} ${styles.overdue}`}>
                      {FORECAST_TEXTS.overdue}
                    </span>
                  )}
                  {!isRecorded && (
                    <span className={table.detail}>{FORECAST_TEXTS.notRecorded}</span>
                  )}
                </td>
                <td className={table.number}>{formatCents(amountCents)}</td>
              </tr>
            ),
          )}
        </tbody>
      </table>
    </div>
  )
}

/** Puts the expenses and the statements together, by day. */
function toLines({ expenses, statements }: Upcoming): readonly Line[] {
  const lines = [
    ...statements.map(({ account, name, dueOn, remainingCents, isOverdue }) => ({
      key: `${account} ${dueOn}`,
      date: dueOn,
      amountCents: remainingCents,
      description: FORECAST_TEXTS.statementOf(name),
      account: '',
      isStatement: true,
      isOverdue,
      isRecorded: true,
    })),
    // Two expenses can be equal: only the place tells them apart.
    ...expenses.map((expense, index) => ({
      ...expense,
      key: `${index} ${expense.date}`,
      isStatement: false,
      isOverdue: false,
    })),
  ]
  return lines.toSorted((left, right) => left.date.localeCompare(right.date))
}
