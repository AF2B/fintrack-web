import { DIRECTION_SIGNS, ENTRY_TEXTS } from '../../constants/entries'
import { FIELD_LABELS, FORM_TEXTS } from '../../constants/fields'
import { HOME_TEXTS } from '../../constants/home'
import type { Category } from '../../hooks/useCategories'
import { useMonthChoice } from '../../hooks/useMonth'
import { type Filter, type Found, useSearch } from '../../hooks/useTransactions'
import { formatCents, formatDate, monthOf } from '../../lib/format'
import { Button } from '../shared/Button'
import { categoryLabel } from '../shared/categoryLabel'
import { Dialog } from '../shared/Dialog'
import { Figures } from '../shared/Figures'
import { Loaded } from '../shared/Loaded'
import table from '../shared/Table.module.css'
import styles from './ReviewDialog.module.css'

/** Lists what matches a filter in every month, and opens the month of an entry. */
export function SearchDialog({
  filter,
  categories,
  onClose,
}: {
  readonly filter: Filter
  readonly categories: readonly Category[]
  readonly onClose: () => void
}) {
  const found = useSearch(filter)
  const choose = useMonthChoice((state) => state.choose)
  const open = (date: string) => {
    onClose()
    choose(monthOf(date))
  }
  return (
    <Dialog title={ENTRY_TEXTS.found} size="wide" onClose={onClose}>
      <Loaded remote={found}>
        {(data) =>
          data.count === 0 ? (
            <p className={table.empty}>{ENTRY_TEXTS.foundNothing}</p>
          ) : (
            <Matches found={data} categories={categories} onOpen={open} />
          )
        }
      </Loaded>
      <div className={styles.buttons}>
        <Button onClick={onClose}>{FORM_TEXTS.close}</Button>
      </div>
    </Dialog>
  )
}

function Matches({
  found: { transactions, count, summary },
  categories,
  onOpen,
}: {
  readonly found: Found
  readonly categories: readonly Category[]
  readonly onOpen: (date: string) => void
}) {
  return (
    <>
      <Figures
        label={ENTRY_TEXTS.found}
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
              <th scope="col" className={table.actions}>
                {ENTRY_TEXTS.actions}
              </th>
            </tr>
          </thead>
          <tbody>
            {transactions.map(
              ({ id, date, description, note, category, direction, amountCents }) => (
                <tr key={id}>
                  <td className={table.date}>{formatDate(date)}</td>
                  <td>
                    {description}
                    {note !== '' && <span className={table.detail}>{note}</span>}
                  </td>
                  <td>{categoryLabel(categories, category)}</td>
                  <td className={table.number}>
                    {DIRECTION_SIGNS[direction]} {formatCents(amountCents)}
                  </td>
                  <td className={table.actions}>
                    <Button
                      kind="quiet"
                      aria-label={ENTRY_TEXTS.openMonthOf(description, formatDate(date))}
                      onClick={() => onOpen(date)}
                    >
                      {ENTRY_TEXTS.openMonth}
                    </Button>
                  </td>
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
