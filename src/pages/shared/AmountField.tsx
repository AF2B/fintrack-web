import { type FieldName, FORM_TEXTS } from '../../constants/fields'
import { parseCents, toAmountText } from '../../lib/format'
import { Field, readText } from './Form'

/**
 * Field of an amount of money.
 *
 * @param props.label - replaces the usual label of the field
 * @param props.note - tells more about the amount
 * @param props.initial - cents that the field starts with
 * @param props.optional - accepts an empty field, which means zero
 */
export function AmountField({
  name,
  label,
  note,
  initial,
  optional = false,
  invalid,
}: {
  readonly name: FieldName
  readonly label?: string | undefined
  readonly note?: string | undefined
  readonly initial: number | undefined
  readonly optional?: boolean
  readonly invalid: readonly string[]
}) {
  return (
    <Field name={name} label={label} note={note} invalid={invalid}>
      {(control) => (
        <input
          {...control}
          required={!optional}
          inputMode="decimal"
          autoComplete="off"
          placeholder={FORM_TEXTS.amountHint}
          defaultValue={initial === undefined ? '' : toAmountText(initial)}
        />
      )}
    </Field>
  )
}

/** Reads an {@link AmountField}: the cents, or `undefined` when it is not an amount. */
export function readCents(data: FormData, name: FieldName): number | undefined {
  const typed = readText(data, name)
  return typed === '' ? 0 : parseCents(typed)
}
