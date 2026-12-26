import { type PointerEvent, useState } from 'react'

import { CHART_TEXTS } from '../../constants/charts'
import { nearestIndex, toPercent } from '../../lib/scale'
import styles from './LineChart.module.css'
import table from './Table.module.css'

/** Half of the chart: from there on, the tip opens to the left. */
const MIDDLE_PERCENT = 50

/** Part of the height that a line of text takes: closer than this, two overlap. */
const LABEL_PERCENT = 9

const FULL_PERCENT = 100

/** Value at one moment. */
export type Point = {
  /** Where the point is in time, in any unit. */
  readonly position: number
  readonly value: number
  readonly label: string
}

/** Point with its place in the chart, in percent. */
type PlacedPoint = Point & { readonly left: number; readonly top: number }

/**
 * Line of a value over time, with the same numbers in a table.
 *
 * @param props.label - what the value is
 * @param props.moment - name of the column with the moments
 * @param props.points - at least one, in order
 * @param props.format - writes a value
 */
export function LineChart({
  label,
  moment,
  points,
  format,
}: {
  readonly label: string
  readonly moment: string
  readonly points: readonly Point[]
  readonly format: (value: number) => string
}) {
  return (
    <figure className={styles.figure}>
      <Plot label={label} points={points} format={format} />
      <details className={styles.details}>
        <summary>{CHART_TEXTS.asTable}</summary>
        <div className={table.frame}>
          <table className={table.table}>
            <thead>
              <tr>
                <th scope="col">{moment}</th>
                <th scope="col" className={table.number}>
                  {label}
                </th>
              </tr>
            </thead>
            <tbody>
              {points.map((point) => (
                <tr key={point.position}>
                  <td>{point.label}</td>
                  <td className={table.number}>{format(point.value)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </details>
    </figure>
  )
}

function Plot({
  label,
  points,
  format,
}: {
  readonly label: string
  readonly points: readonly Point[]
  readonly format: (value: number) => string
}) {
  const [active, setActive] = useState<number>()
  const values = points.map(({ value }) => value)
  // Zero is always in sight, so that the height of the line never misleads.
  const highest = Math.max(0, ...values)
  const lowest = Math.min(0, ...values)
  const placed = place(points, highest, lowest)
  const activePoint = active === undefined ? undefined : placed[active]

  const follow = (event: PointerEvent<HTMLDivElement>) => {
    const box = event.currentTarget.getBoundingClientRect()
    const target = toPercent(event.clientX, box.left, box.right)
    setActive(
      nearestIndex(
        placed.map(({ left }) => left),
        target,
      ),
    )
  }

  return (
    <div className={styles.chart}>
      <div className={styles.scale} aria-hidden="true">
        {scaleOf(highest, lowest).map((value) => (
          <span key={value} style={{ top: `${toPercent(value, highest, lowest)}%` }}>
            {format(value)}
          </span>
        ))}
      </div>
      <div
        className={styles.plot}
        onPointerMove={follow}
        onPointerDown={follow}
        onPointerLeave={() => setActive(undefined)}
      >
        <svg
          role="img"
          aria-label={label}
          viewBox="0 0 100 100"
          preserveAspectRatio="none"
          className={styles.svg}
        >
          <line
            x1="0"
            x2="100"
            y1={toPercent(0, highest, lowest)}
            y2={toPercent(0, highest, lowest)}
            className={styles.zero}
          />
          <polyline
            points={placed.map(({ left, top }) => `${left},${top}`).join(' ')}
            className={styles.line}
          />
        </svg>
        {placed.length === 1 && placed.map((point) => <Dot key={point.position} point={point} />)}
        {activePoint !== undefined && <Tip point={activePoint} text={format(activePoint.value)} />}
      </div>
      <div className={styles.moments} aria-hidden="true">
        <span>{points[0]?.label}</span>
        {points.length > 1 && <span>{points.at(-1)?.label}</span>}
      </div>
    </div>
  )
}

/** Values beside the chart. Zero gives way to an end that is too close to it. */
function scaleOf(highest: number, lowest: number): readonly number[] {
  const zero = toPercent(0, highest, lowest)
  const hasRoom = zero >= LABEL_PERCENT && zero <= FULL_PERCENT - LABEL_PERCENT
  return [...new Set(hasRoom ? [highest, 0, lowest] : [highest, lowest])]
}

function Dot({ point }: { readonly point: PlacedPoint }) {
  return <span className={styles.dot} style={{ left: `${point.left}%`, top: `${point.top}%` }} />
}

function Tip({ point, text }: { readonly point: PlacedPoint; readonly text: string }) {
  return (
    <>
      <span className={styles.cursor} style={{ left: `${point.left}%` }} />
      <Dot point={point} />
      <span
        className={point.left > MIDDLE_PERCENT ? styles.tipLeft : styles.tipRight}
        style={{ left: `${point.left}%` }}
      >
        <strong>{text}</strong>
        {point.label}
      </span>
    </>
  )
}

function place(points: readonly Point[], highest: number, lowest: number): readonly PlacedPoint[] {
  const first = points[0]?.position ?? 0
  const last = points.at(-1)?.position ?? 0
  return points.map((point) => ({
    ...point,
    left: toPercent(point.position, first, last),
    top: toPercent(point.value, highest, lowest),
  }))
}
