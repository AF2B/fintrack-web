import { DIRECTION_SIGNS, ENTRY_TEXTS } from '../../constants/entries'
import { FIELD_LABELS } from '../../constants/fields'
import { HOME_TEXTS } from '../../constants/home'
import type { Category } from '../../hooks/useCategories'
import type { Found } from '../../hooks/useTransactions'
import { formatCents, formatDate } from '../../lib/format'
import { Button } from './Button'
import { categoryLabel } from './categoryLabel'
import { Figures } from './Figures'
import styles from './FoundEntries.module.css'
import table from './Table.module.css'

/**
 * Entries of any month, with their totals.
 *
 * @param props.label - names the totals
 * @param props.onOpen - opens the month of a day; missing when there is no such action
 */
export function FoundEntries({
  label,
  found: { transactions, count, summary },
  categories,
  onOpen,
}: {
  readonly label: string
  readonly found: Found
  readonly categories: readonly Category[]
  readonly onOpen?: (date: string) => void
}) {
  return (
    <>
      <Figures
        label={label}
        figures={[
          { label: HOME_TEXTS.income, value: formatCents(summary.incomeCents) },
          { label: HOME_TEXTS.expense, value: formatCents(summary.expenseCents) },
        ]}
      />
      <div className={`${table.frame} ${styles.lines}`}>
        <table className={table.table}>
          <thead>
            <tr>
              <th scope="col">{FIELD_LABELS.date}</th>
              <th scope="col">{FIELD_LABELS.description}</th>
              <th scope="col">{FIELD_LABELS.category}</th>
              <th scope="col" className={table.number}>
                {FIELD_LABELS.amount_cents}
              </th>
              {onOpen !== undefined && (
                <th scope="col" className={table.actions}>
                  {ENTRY_TEXTS.actions}
                </th>
              )}
            </tr>
          </thead>
          <tbody>
            {transactions.map(
              ({ id, date, description, note, category, direction, amountCents }) => (
                <tr key={id}>
                  <td className={table.date}>{formatDate(date)}</td>
                  <td className={table.words}>
                    {description}
                    {note !== '' && <span className={table.detail}>{note}</span>}
                  </td>
                  <td>{categoryLabel(categories, category)}</td>
                  <td className={table.number}>
                    {DIRECTION_SIGNS[direction]} {formatCents(amountCents)}
                  </td>
                  {onOpen !== undefined && (
                    <td className={table.actions}>
                      <Button
                        kind="quiet"
                        aria-label={ENTRY_TEXTS.openMonthOf(description, formatDate(date))}
                        onClick={() => onOpen(date)}
                      >
                        {ENTRY_TEXTS.openMonth}
                      </Button>
                    </td>
                  )}
                </tr>
              ),
            )}
          </tbody>
        </table>
      </div>
      <p className={styles.count}>{ENTRY_TEXTS.foundCount(transactions.length, count)}</p>
    </>
  )
}
