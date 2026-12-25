import { DIRECTION_LABELS, DIRECTION_SIGNS, ENTRY_TEXTS } from '../../constants/entries'
import { FIELD_LABELS, FORM_TEXTS } from '../../constants/fields'
import type { Category } from '../../hooks/useCategories'
import type { Change } from '../../hooks/useChange'
import type { Transaction } from '../../hooks/useTransactions'
import { formatCents, formatDate } from '../../lib/format'
import { Button } from '../shared/Button'
import { categoryLabel } from '../shared/categoryLabel'
import { ConfirmButton } from '../shared/ConfirmButton'
import table from '../shared/Table.module.css'
import styles from './TransactionTable.module.css'

/**
 * Entries, one per line.
 *
 * @param props.remove - deletes an entry, once a person confirms
 */
export function TransactionTable({
  transactions,
  count,
  categories,
  closed,
  remove,
  onEdit,
}: {
  readonly transactions: readonly Transaction[]
  readonly count: number
  readonly categories: readonly Category[]
  readonly closed: boolean
  readonly remove: Change<Transaction>
  readonly onEdit: (transaction: Transaction) => void
}) {
  return (
    <>
      <div className={table.frame}>
        <table className={table.table}>
          <thead>
            <tr>
              <th scope="col">{FIELD_LABELS.date}</th>
              <th scope="col">{FIELD_LABELS.description}</th>
              <th scope="col">{FIELD_LABELS.category}</th>
              <th scope="col">{FIELD_LABELS.direction}</th>
              <th scope="col" className={table.number}>
                {FIELD_LABELS.amount_cents}
              </th>
              {!closed && (
                <th scope="col" className={table.actions}>
                  {ENTRY_TEXTS.actions}
                </th>
              )}
            </tr>
          </thead>
          <tbody>
            {transactions.map((transaction) => (
              <tr key={transaction.id}>
                <td className={table.date}>{formatDate(transaction.date)}</td>
                <td>
                  <Description transaction={transaction} />
                </td>
                <td>{categoryLabel(categories, transaction.category)}</td>
                <td className={table.muted}>{DIRECTION_LABELS[transaction.direction]}</td>
                <td className={table.number}>
                  {DIRECTION_SIGNS[transaction.direction]} {formatCents(transaction.amountCents)}
                </td>
                {!closed && (
                  <td className={table.actions}>
                    <Button
                      kind="quiet"
                      aria-label={`${FORM_TEXTS.edit} ${transaction.description}`}
                      onClick={() => onEdit(transaction)}
                    >
                      {FORM_TEXTS.edit}
                    </Button>
                    <ConfirmButton
                      kind="quiet"
                      label={FORM_TEXTS.delete}
                      accessibleLabel={`${FORM_TEXTS.delete} ${transaction.description}`}
                      title={ENTRY_TEXTS.deleteTitle}
                      question={ENTRY_TEXTS.deleteQuestion(transaction.description)}
                      confirm={FORM_TEXTS.delete}
                      change={remove}
                      input={transaction}
                    />
                  </td>
                )}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <p className={styles.count}>{ENTRY_TEXTS.count(transactions.length, count)}</p>
    </>
  )
}

function Description({ transaction }: { readonly transaction: Transaction }) {
  const { description, installment, note } = transaction
  return (
    <>
      {description}
      {installment !== undefined && (
        <span className={styles.installment}>
          {ENTRY_TEXTS.installment(installment.number, installment.count)}
        </span>
      )}
      {note !== '' && <span className={styles.note}>{note}</span>}
    </>
  )
}
