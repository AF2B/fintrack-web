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

/** Horizontal bars. The text says everything, so the bar itself is decoration. */
export function Bars({ bars }: { readonly bars: readonly Bar[] }) {
  return (
    <ul className={styles.bars}>
      {bars.map((bar) => (
        <li key={bar.key}>
          <span>{bar.label}</span>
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
