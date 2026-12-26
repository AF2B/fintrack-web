import { useState } from 'react'

import { COMMITMENT_TEXTS, DAY_LIMITS } from '../../constants/commitments'
import type { Category } from '../../hooks/useCategories'
import { type Recurring, useCreateRecurring, useUpdateRecurring } from '../../hooks/useRecurring'
import type { Transaction } from '../../hooks/useTransactions'
import { dayOf } from '../../lib/format'
import { Dialog } from './Dialog'
import { EntryFields } from './EntryFields'
import { Field, Form, readText } from './Form'
import { readMovement } from './readMovement'

/**
 * Creates a recurring entry, or changes one.
 *
 * @param props.recurring - what to change; undefined for a new one
 * @param props.source - entry to repeat, which stays as the one of its month; its values
 *   may be the ones that a person was typing
 */
export function RecurringDialog({
  recurring,
  source,
  categories,
  onClose,
}: {
  readonly recurring?: Recurring | undefined
  readonly source?: Transaction
  readonly categories: readonly Category[]
  readonly onClose: () => void
}) {
  const create = useCreateRecurring()
  const update = useUpdateRecurring()
  const [invalid, setInvalid] = useState<readonly string[]>([])
  const change = recurring === undefined ? create : update
  const refused = [...invalid, ...(change.failure?.fields ?? [])]

  const submit = (data: FormData) => {
    const { movement, invalid: found } = readMovement(data)
    setInvalid(found)
    if (movement === undefined) {
      return
    }
    const input = { ...movement, day: Number(readText(data, 'day')) }
    if (recurring === undefined) {
      create.run({ input, source: source?.id }, onClose)
    } else {
      update.run({ id: recurring.id, input }, onClose)
    }
  }

  return (
    <Dialog
      title={
        recurring === undefined ? COMMITMENT_TEXTS.addRecurring : COMMITMENT_TEXTS.editRecurring
      }
      onClose={onClose}
    >
      {source !== undefined && <p>{COMMITMENT_TEXTS.repeatNote}</p>}
      <Form
        onSubmit={submit}
        onCancel={onClose}
        isRunning={change.isRunning}
        failure={change.failure}
      >
        <EntryFields initial={recurring ?? source} categories={categories} invalid={refused}>
          <Field name="day" invalid={refused}>
            {(control) => (
              <input
                {...control}
                type="number"
                required
                min={DAY_LIMITS.min}
                max={DAY_LIMITS.max}
                defaultValue={
                  recurring?.day ?? (source === undefined ? DAY_LIMITS.min : dayOf(source.date))
                }
              />
            )}
          </Field>
        </EntryFields>
      </Form>
    </Dialog>
  )
}
