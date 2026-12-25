import { useState } from 'react'

import { COMMITMENT_TEXTS, DAY_LIMITS } from '../../constants/commitments'
import type { Category } from '../../hooks/useCategories'
import { type Recurring, useCreateRecurring, useUpdateRecurring } from '../../hooks/useRecurring'
import { Dialog } from '../shared/Dialog'
import { EntryFields } from '../shared/EntryFields'
import { Field, Form, readText } from '../shared/Form'
import { readMovement } from '../shared/readMovement'

/**
 * Creates a recurring entry, or changes one.
 *
 * @param props.recurring - what to change; undefined for a new one
 */
export function RecurringDialog({
  recurring,
  categories,
  onClose,
}: {
  readonly recurring: Recurring | undefined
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
      create.run(input, onClose)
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
      <Form
        onSubmit={submit}
        onCancel={onClose}
        isRunning={change.isRunning}
        failure={change.failure}
      >
        <EntryFields initial={recurring} categories={categories} invalid={refused}>
          <Field name="day" invalid={refused}>
            {(control) => (
              <input
                {...control}
                type="number"
                required
                min={DAY_LIMITS.min}
                max={DAY_LIMITS.max}
                defaultValue={recurring?.day ?? DAY_LIMITS.min}
              />
            )}
          </Field>
        </EntryFields>
      </Form>
    </Dialog>
  )
}
