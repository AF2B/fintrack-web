import { useState } from 'react'

import { COMMITMENT_TEXTS, INSTALLMENT_LIMITS } from '../../constants/commitments'
import type { Category } from '../../hooks/useCategories'
import { useRequestKey } from '../../hooks/useChange'
import { useCreatePlan } from '../../hooks/useInstallments'
import { Dialog } from '../shared/Dialog'
import { EntryFields } from '../shared/EntryFields'
import { Field, Form, readText } from '../shared/Form'
import { firstDateOf, readMovement } from '../shared/readMovement'

/**
 * Splits a purchase over months.
 *
 * @param props.month - month of the first installment, until a person changes it
 */
export function PurchaseDialog({
  month,
  categories,
  onClose,
}: {
  readonly month: string
  readonly categories: readonly Category[]
  readonly onClose: () => void
}) {
  const key = useRequestKey()
  const create = useCreatePlan()
  const [invalid, setInvalid] = useState<readonly string[]>([])
  const refused = [...invalid, ...(create.failure?.fields ?? [])]

  const submit = (data: FormData) => {
    const { movement, invalid: found } = readMovement(data)
    setInvalid(found)
    if (movement !== undefined) {
      const entry = { ...movement, date: readText(data, 'date') }
      create.run({ key, entry, installments: Number(readText(data, 'installments')) }, onClose)
    }
  }

  return (
    <Dialog title={COMMITMENT_TEXTS.addPlan} onClose={onClose}>
      <Form
        onSubmit={submit}
        onCancel={onClose}
        isRunning={create.isRunning}
        failure={create.failure}
      >
        <EntryFields
          initial={undefined}
          categories={categories}
          amountLabel={COMMITMENT_TEXTS.totalAmount}
          invalid={refused}
        >
          <Field name="installments" invalid={refused}>
            {(control) => (
              <input
                {...control}
                type="number"
                required
                min={INSTALLMENT_LIMITS.min}
                max={INSTALLMENT_LIMITS.max}
                defaultValue={INSTALLMENT_LIMITS.min}
              />
            )}
          </Field>
          <Field name="date" label={COMMITMENT_TEXTS.firstDate} invalid={refused}>
            {(control) => (
              <input {...control} type="date" required defaultValue={firstDateOf(month)} />
            )}
          </Field>
        </EntryFields>
      </Form>
    </Dialog>
  )
}
