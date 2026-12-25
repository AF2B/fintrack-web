import type { ReactNode } from 'react'

import { DIRECTION_LABELS, ENTRY_LIMITS } from '../../constants/entries'
import type { Category } from '../../hooks/useCategories'
import { DIRECTIONS, type Movement } from '../../hooks/useTransactions'
import { AmountField } from './AmountField'
import { categoryLabel, selectableCategories } from './categoryLabel'
import { Field } from './Form'

/**
 * Fields of an entry, whenever it happens.
 *
 * @param props.initial - movement being changed; missing for a new one
 * @param props.amountLabel - replaces the usual label of the amount
 * @param props.children - fields that say when it happens
 */
export function EntryFields({
  initial,
  children,
  categories,
  amountLabel,
  invalid,
}: {
  readonly initial: Movement | undefined
  readonly categories: readonly Category[]
  readonly amountLabel?: string
  readonly invalid: readonly string[]
  readonly children: ReactNode
}) {
  return (
    <>
      <Field name="description" invalid={invalid}>
        {(control) => (
          <input
            {...control}
            required
            maxLength={ENTRY_LIMITS.description}
            defaultValue={initial?.description}
          />
        )}
      </Field>
      <AmountField
        name="amount_cents"
        label={amountLabel}
        initial={initial?.amountCents}
        invalid={invalid}
      />
      <Field name="direction" invalid={invalid}>
        {(control) => (
          <select {...control} defaultValue={initial?.direction}>
            {DIRECTIONS.map((direction) => (
              <option key={direction} value={direction}>
                {DIRECTION_LABELS[direction]}
              </option>
            ))}
          </select>
        )}
      </Field>
      <Field name="category" invalid={invalid}>
        {(control) => (
          <select {...control} defaultValue={initial?.category}>
            {selectableCategories(categories, initial?.category).map(({ id }) => (
              <option key={id} value={id}>
                {categoryLabel(categories, id)}
              </option>
            ))}
          </select>
        )}
      </Field>
      {children}
      <Field name="note" invalid={invalid}>
        {(control) => (
          <input {...control} maxLength={ENTRY_LIMITS.note} defaultValue={initial?.note} />
        )}
      </Field>
    </>
  )
}
