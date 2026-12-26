import { DIRECTION_LABELS, DIRECTION_SIGNS, ENTRY_TEXTS } from '../../constants/entries'
import { FIELD_LABELS, FORM_TEXTS } from '../../constants/fields'
import { RECEIPT_TEXTS } from '../../constants/receipts'
import type { Category } from '../../hooks/useCategories'
import type { Change } from '../../hooks/useChange'
import type { Transaction } from '../../hooks/useTransactions'
import { formatCents, formatDate } from '../../lib/format'
import { ItemsButton } from '../coupon/ItemsButton'
import { AccountDetail } from '../shared/AccountDetail'
import { Button } from '../shared/Button'
import { categoryLabel } from '../shared/categoryLabel'
import { ConfirmButton } from '../shared/ConfirmButton'
import table from '../shared/Table.module.css'
import { identify } from './identify'
import { ReceiptLink } from './ReceiptLink'
import styles from './TransactionTable.module.css'

/**
 * Entries, one per line.
 *
 * @param props.selected - identifiers of the marked entries
 * @param props.onSelect - marks exactly these entries
 * @param props.remove - deletes entries, once a person confirms
 * @param props.onProve - attaches the file that proves an entry
 */
export function TransactionTable({
  transactions,
  count,
  categories,
  closed,
  selected,
  onSelect,
  remove,
  onEdit,
  onProve,
}: {
  readonly transactions: readonly Transaction[]
  readonly count: number
  readonly categories: readonly Category[]
  readonly closed: boolean
  readonly selected: ReadonlySet<string>
  readonly onSelect: (ids: ReadonlySet<string>) => void
  readonly remove: Change<readonly Transaction[]>
  readonly onEdit: (transaction: Transaction) => void
  readonly onProve: (transaction: Transaction) => void
}) {
  const isAllMarked = transactions.every(({ id }) => selected.has(id))
  const mark = (id: string, isMarked: boolean) => {
    const next = new Set(selected)
    if (isMarked) {
      next.add(id)
    } else {
      next.delete(id)
    }
    onSelect(next)
  }
  return (
    <>
      <div className={table.frame}>
        <table className={`${table.table} ${styles.entries}`}>
          <thead>
            <tr>
              {!closed && (
                <th scope="col">
                  <input
                    type="checkbox"
                    className={table.check}
                    aria-label={ENTRY_TEXTS.markAll}
                    checked={isAllMarked}
                    onChange={() =>
                      onSelect(new Set(isAllMarked ? [] : transactions.map(({ id }) => id)))
                    }
                  />
                </th>
              )}
              <th scope="col">{FIELD_LABELS.date}</th>
              <th scope="col">{FIELD_LABELS.description}</th>
              <th scope="col">{FIELD_LABELS.category}</th>
              <th scope="col" className={styles.direction}>
                {FIELD_LABELS.direction}
              </th>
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
                {!closed && (
                  <td className={styles.check}>
                    <input
                      type="checkbox"
                      className={table.check}
                      aria-label={ENTRY_TEXTS.mark(
                        transaction.description,
                        formatDate(transaction.date),
                      )}
                      checked={selected.has(transaction.id)}
                      onChange={(event) => mark(transaction.id, event.target.checked)}
                    />
                  </td>
                )}
                <td className={`${table.date} ${styles.day}`}>{formatDate(transaction.date)}</td>
                <td className={`${table.words} ${styles.what}`}>
                  <Description transaction={transaction} closed={closed} />
                </td>
                <td className={styles.category}>
                  {categoryLabel(categories, transaction.category)}
                  <AccountDetail id={transaction.account} />
                </td>
                <td className={`${table.muted} ${styles.direction}`}>
                  {DIRECTION_LABELS[transaction.direction]}
                </td>
                <td className={`${table.number} ${styles.amount}`}>
                  {DIRECTION_SIGNS[transaction.direction]} {formatCents(transaction.amountCents)}
                </td>
                {!closed && (
                  <td className={`${table.actions} ${styles.actions}`}>
                    <Button
                      kind="quiet"
                      aria-label={`${FORM_TEXTS.edit} ${identify(transaction)}`}
                      onClick={() => onEdit(transaction)}
                    >
                      {FORM_TEXTS.edit}
                    </Button>
                    <Button
                      kind="quiet"
                      aria-label={RECEIPT_TEXTS.of(identify(transaction))}
                      onClick={() => onProve(transaction)}
                    >
                      {RECEIPT_TEXTS.title}
                    </Button>
                    <ConfirmButton
                      kind="quiet"
                      label={FORM_TEXTS.delete}
                      accessibleLabel={`${FORM_TEXTS.delete} ${identify(transaction)}`}
                      title={ENTRY_TEXTS.deleteTitle}
                      question={ENTRY_TEXTS.deleteQuestion(
                        transaction.description,
                        formatDate(transaction.date),
                        formatCents(transaction.amountCents),
                      )}
                      confirm={FORM_TEXTS.delete}
                      change={remove}
                      input={[transaction]}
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

function Description({
  transaction,
  closed,
}: {
  readonly transaction: Transaction
  readonly closed: boolean
}) {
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
      {transaction.hasReceipt && (
        <span className={styles.note}>
          <ReceiptLink transaction={transaction} />
        </span>
      )}
      {transaction.hasCoupon && (
        <span className={styles.note}>
          <ItemsButton id={transaction.id} name={identify(transaction)} closed={closed} />
        </span>
      )}
    </>
  )
}
