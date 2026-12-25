import { ENTRY_TEXTS } from '../../constants/entries'
import type { TagTotal } from '../../hooks/useTransactions'
import { formatCents } from '../../lib/format'
import styles from './TagBar.module.css'

/**
 * Tags of a month, each one with what it adds up to. Choosing one lists only its
 * entries, and choosing it again lists all.
 *
 * @param props.chosen - tag of the filter, or an empty text
 */
export function TagBar({
  tags,
  chosen,
  onChoose,
}: {
  readonly tags: readonly TagTotal[]
  readonly chosen: string
  readonly onChoose: (tag: string) => void
}) {
  if (tags.length === 0) {
    return null
  }
  return (
    <ul className={styles.tags} aria-label={ENTRY_TEXTS.tags}>
      {tags.map(({ tag, count, incomeCents, expenseCents }) => (
        <li key={tag}>
          <button
            type="button"
            className={styles.tag}
            aria-pressed={tag === chosen}
            onClick={() => onChoose(tag === chosen ? '' : tag)}
          >
            <span>#{tag}</span>
            <span className={styles.total}>
              {ENTRY_TEXTS.tagCount(count)}
              {expenseCents > 0 && ` · − ${formatCents(expenseCents)}`}
              {incomeCents > 0 && ` · + ${formatCents(incomeCents)}`}
            </span>
          </button>
        </li>
      ))}
    </ul>
  )
}
