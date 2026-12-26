import { type ReactNode, useRef, useState } from 'react'

import { DIRECTION_LABELS, ENTRY_LIMITS, ENTRY_TEXTS } from '../../constants/entries'
import type { Category } from '../../hooks/useCategories'
import { useSuggestion } from '../../hooks/useSuggestion'
import { DIRECTIONS, type Direction, type Movement } from '../../hooks/useTransactions'
import { AccountField } from './AccountField'
import { AmountField } from './AmountField'
import { categoryLabel, isOnlyIncome, selectableCategories } from './categoryLabel'
import { Field } from './Form'
import { optionName } from './optionName'

/**
 * Fields of an entry, whenever it happens. The description of a new one suggests its
 * category, until the person chooses it.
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
  const options = selectableCategories(categories, initial?.category)
  const [category, setCategory] = useState(initial?.category ?? options[0]?.id)
  const [direction, setDirection] = useState<Direction>(initial?.direction ?? DIRECTIONS[0])

  const isChosen = useRef(initial !== undefined)
  const [isSuggested, setIsSuggested] = useState(false)
  const suggest = useSuggestion((suggestion) => {
    // The person may have chosen while the server was thinking.
    if (!isChosen.current && options.some(({ id }) => id === suggestion.category)) {
      setCategory(suggestion.category)
      setDirection(suggestion.direction)
      setIsSuggested(true)
    }
  })

  const chooseCategory = (id: string) => {
    isChosen.current = true
    setIsSuggested(false)
    const isIncome = isOnlyIncome(categories, id)
    // A salary comes in. Any other choice of the person stays as it is.
    if (isIncome !== isOnlyIncome(categories, category)) {
      setDirection(isIncome ? 'entrada' : 'saida')
    }
    setCategory(id)
  }

  return (
    <>
      <Field name="description" invalid={invalid}>
        {(control) => (
          <input
            {...control}
            required
            maxLength={ENTRY_LIMITS.description}
            defaultValue={initial?.description}
            onBlur={(event) => {
              if (!isChosen.current) {
                suggest(event.target.value.trim())
              }
            }}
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
          <select
            {...control}
            value={direction}
            onChange={(event) => {
              isChosen.current = true // a suggestion would undo it
              setDirection(DIRECTIONS.find((code) => code === event.target.value) ?? direction)
            }}
          >
            {DIRECTIONS.map((code) => (
              <option key={code} value={code}>
                {DIRECTION_LABELS[code]}
              </option>
            ))}
          </select>
        )}
      </Field>
      <Field
        name="category"
        note={isSuggested ? ENTRY_TEXTS.suggested : undefined}
        invalid={invalid}
      >
        {(control) => (
          <select
            {...control}
            value={category}
            onChange={(event) => chooseCategory(event.target.value)}
          >
            {options.map(({ id, removed }) => (
              <option key={id} value={id}>
                {optionName(categoryLabel(categories, id), removed)}
              </option>
            ))}
          </select>
        )}
      </Field>
      <AccountField initial={initial?.account ?? ''} invalid={invalid} />
      {children}
      <Field name="note" invalid={invalid}>
        {(control) => (
          <input
            {...control}
            maxLength={ENTRY_LIMITS.note}
            placeholder={ENTRY_TEXTS.tagHint}
            defaultValue={initial?.note}
          />
        )}
      </Field>
    </>
  )
}
