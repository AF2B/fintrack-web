import { BATCH_TEXTS } from '../../constants/batch'
import { DIRECTION_SIGNS } from '../../constants/entries'
import type { Account } from '../../hooks/useAccounts'
import type { Category } from '../../hooks/useCategories'
import { formatCents, formatDate } from '../../lib/format'
import { accountName } from '../shared/accountName'
import { categoryLabel, selectableCategories } from '../shared/categoryLabel'
import { optionName } from '../shared/optionName'
import table from '../shared/Table.module.css'
import type { Line } from './ReviewDialog'
import styles from './ReviewDialog.module.css'

/** Entry of a file: whether to record it, and in which category. */
export function ReviewRow({
  line: { entry, isChosen },
  accounts,
  categories,
  onChoose,
  onCategory,
}: {
  readonly line: Line
  /** Every account, removed ones included: a file may name one of them. */
  readonly accounts: readonly Account[]
  readonly categories: readonly Category[]
  readonly onChoose: (isChosen: boolean) => void
  readonly onCategory: (category: string) => void
}) {
  const date = formatDate(entry.date)
  return (
    <tr className={isChosen ? undefined : styles.left}>
      <td>
        <input
          type="checkbox"
          className={table.check}
          aria-label={BATCH_TEXTS.choose(entry.description, date)}
          checked={isChosen}
          disabled={entry.closed}
          onChange={(event) => onChoose(event.target.checked)}
        />
      </td>
      <td className={table.date}>{date}</td>
      <td className={table.words}>
        {entry.description}
        {entry.account !== '' && (
          <span className={table.detail}>{accountName(accounts, entry.account)}</span>
        )}
        {entry.closed && <span className={table.detail}>{BATCH_TEXTS.closedMonth}</span>}
        {entry.repeats !== undefined && (
          <span className={table.detail}>{BATCH_TEXTS.repeats(entry.repeats)}</span>
        )}
        {entry.note !== '' && <span className={table.detail}>{entry.note}</span>}
      </td>
      <td>
        <select
          className={styles.category}
          aria-label={BATCH_TEXTS.categoryOf(entry.description, date)}
          value={entry.category}
          disabled={entry.closed}
          onChange={(event) => onCategory(event.target.value)}
        >
          {selectableCategories(categories, entry.category).map(({ id, removed }) => (
            <option key={id} value={id}>
              {optionName(categoryLabel(categories, id), removed)}
            </option>
          ))}
        </select>
      </td>
      <td className={table.number}>
        {DIRECTION_SIGNS[entry.direction]} {formatCents(entry.amountCents)}
      </td>
    </tr>
  )
}
