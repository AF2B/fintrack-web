import styles from './Figures.module.css'

/** Number that opens a page. */
export type Figure = { readonly label: string; readonly value: string }

/**
 * Row of numbers, the first one being the one that matters the most.
 *
 * @param props.label - what the numbers are about
 */
export function Figures({
  label,
  figures,
}: {
  readonly label: string
  readonly figures: readonly Figure[]
}) {
  return (
    <dl aria-label={label} className={styles.figures}>
      {figures.map((figure) => (
        <div key={figure.label} className={styles.figure}>
          <dt>{figure.label}</dt>
          <dd>{figure.value}</dd>
        </div>
      ))}
    </dl>
  )
}
