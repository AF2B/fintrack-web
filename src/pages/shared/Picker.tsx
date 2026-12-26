import { useId } from 'react'

import styles from './Picker.module.css'

/** Choice of a {@link Picker}. */
export type Option = { readonly value: string; readonly label: string }

/**
 * Choice beside the title of a page.
 *
 * @param props.onChoose - receives the value of the chosen option
 */
export function Picker({
  label,
  value,
  options,
  onChoose,
}: {
  readonly label: string
  readonly value: string
  readonly options: readonly Option[]
  readonly onChoose: (value: string) => void
}) {
  const id = useId()
  return (
    <div className={styles.picker}>
      <label htmlFor={id}>{label}</label>
      <select id={id} value={value} onChange={(event) => onChoose(event.target.value)}>
        {options.map((option) => (
          <option key={option.value} value={option.value}>
            {option.label}
          </option>
        ))}
      </select>
    </div>
  )
}
