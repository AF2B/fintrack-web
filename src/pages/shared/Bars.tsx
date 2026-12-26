import styles from './Bars.module.css'

const FULL_BP = 10_000

/** Line of a bar chart. */
export type Bar = {
  readonly key: string
  readonly label: string
  readonly value: string
  /** Size of the bar in basis points: more than 10,000 fills the line. */
  readonly shareBp: number
  /** Marks something that passed its limit. */
  readonly isOver?: boolean
}

/**
 * Horizontal bars. The text says everything, so the bar itself is decoration.
 *
 * @param props.onChoose - opens what is behind a bar, by its key
 */
export function Bars({
  bars,
  onChoose,
}: {
  readonly bars: readonly Bar[]
  readonly onChoose?: (key: string) => void
}) {
  return (
    <ul className={styles.bars}>
      {bars.map((bar) => (
        <li key={bar.key}>
          {onChoose === undefined ? (
            <span>{bar.label}</span>
          ) : (
            <button type="button" className={styles.choice} onClick={() => onChoose(bar.key)}>
              {bar.label}
            </button>
          )}
          <span className={styles.value}>{bar.value}</span>
          <span className={styles.track} aria-hidden="true">
            <span
              className={bar.isOver === true ? styles.over : styles.bar}
              style={{ inlineSize: `${(Math.min(bar.shareBp, FULL_BP) / FULL_BP) * 100}%` }}
            />
          </span>
        </li>
      ))}
    </ul>
  )
}
