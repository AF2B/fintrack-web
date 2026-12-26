import { type FieldName, FORM_TEXTS } from '../../constants/fields'
import { Field } from './Form'

/** What a browser without a control for months, such as Firefox, accepts as text. */
const MONTH_PATTERN = String.raw`\d{4}-(0[1-9]|1[0-2])`

/**
 * Month of a year, as `2026-04`.
 *
 * @param props.initial - month to start with
 * @param props.required - whether it may stay empty
 */
export function MonthField({
  name,
  initial,
  required = false,
  note,
  invalid,
}: {
  readonly name: FieldName
  readonly initial?: string | undefined
  readonly required?: boolean
  readonly note?: string
  readonly invalid: readonly string[]
}) {
  return (
    <Field name={name} note={note} invalid={invalid}>
      {(control) => (
        <input
          {...control}
          type="month"
          required={required}
          pattern={MONTH_PATTERN}
          placeholder={FORM_TEXTS.monthHint}
          defaultValue={initial}
        />
      )}
    </Field>
  )
}
