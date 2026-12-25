import { useId } from 'react'

import { HOME_TEXTS } from '../../constants/home'
import { type MonthSelection, useMonthChoice } from '../../hooks/useMonth'
import { formatMonth } from '../../lib/format'
import styles from './MonthPicker.module.css'

/** Chooses the month of every page. */
export function MonthPicker({ selection }: { readonly selection: MonthSelection }) {
  const id = useId()
  const choose = useMonthChoice((state) => state.choose)
  return (
    <div className={styles.picker}>
      <label htmlFor={id}>{HOME_TEXTS.month}</label>
      <select id={id} value={selection.month} onChange={(event) => choose(event.target.value)}>
        {selection.months.map((month) => (
          <option key={month} value={month}>
            {formatMonth(month)}
          </option>
        ))}
      </select>
    </div>
  )
}
