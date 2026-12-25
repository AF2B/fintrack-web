import { useState } from 'react'

import { ENTRY_TEXTS } from '../../constants/entries'
import type { Category } from '../../hooks/useCategories'
import { useRequestKey } from '../../hooks/useChange'
import { useMonthChoice } from '../../hooks/useMonth'
import {
  type Entry,
  type Transaction,
  useCreateTransaction,
  useUpdateTransaction,
} from '../../hooks/useTransactions'
import { monthOf } from '../../lib/format'
import { Dialog } from '../shared/Dialog'
import { EntryFields } from '../shared/EntryFields'
import { Field, Form, readText } from '../shared/Form'
import { firstDateOf, readMovement } from '../shared/readMovement'

/**
 * Creates an entry, or changes one.
 *
 * @param props.month - month being shown, where a new entry starts
 * @param props.transaction - entry to change; missing for a new one
 */
export function EntryDialog({
  month,
  transaction,
  categories,
  onClose,
}: {
  readonly month: string
  readonly transaction?: Transaction
  readonly categories: readonly Category[]
  readonly onClose: () => void
}) {
  const key = useRequestKey()
  const create = useCreateTransaction()
  const update = useUpdateTransaction()
  const choose = useMonthChoice((state) => state.choose)
  const [invalid, setInvalid] = useState<readonly string[]>([])
  const change = transaction === undefined ? create : update
  const refused = [...invalid, ...(change.failure?.fields ?? [])]

  const submit = (data: FormData) => {
    const { movement, invalid: found } = readMovement(data)
    setInvalid(found)
    if (movement !== undefined) {
      save({ ...movement, date: readText(data, 'date') })
    }
  }
  const save = (entry: Entry) => {
    const finish = () => {
      choose(monthOf(entry.date)) // shows where the entry went
      onClose()
    }
    if (transaction === undefined) {
      create.run({ key, entry }, finish)
    } else {
      update.run({ id: transaction.id, entry }, finish)
    }
  }

  return (
    <Dialog
      title={transaction === undefined ? ENTRY_TEXTS.add : ENTRY_TEXTS.edit}
      onClose={onClose}
    >
      <Form
        onSubmit={submit}
        onCancel={onClose}
        isRunning={change.isRunning}
        failure={change.failure}
      >
        <EntryFields initial={transaction} categories={categories} invalid={refused}>
          <Field name="date" invalid={refused}>
            {(control) => (
              <input
                {...control}
                type="date"
                required
                defaultValue={transaction?.date ?? firstDateOf(month)}
              />
            )}
          </Field>
        </EntryFields>
      </Form>
    </Dialog>
  )
}
