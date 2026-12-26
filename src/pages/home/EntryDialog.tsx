import { useRef, useState } from 'react'

import { COMMITMENT_TEXTS } from '../../constants/commitments'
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
import { Button } from '../shared/Button'
import { Dialog } from '../shared/Dialog'
import { EntryFields } from '../shared/EntryFields'
import { Field, Form, readText } from '../shared/Form'
import { firstDateOf, readMovement } from '../shared/readMovement'
import { RecurringDialog } from '../shared/RecurringDialog'
import styles from './EntryDialog.module.css'

/**
 * Creates an entry, or changes one. An entry can also be the start of a new one,
 * or of one that repeats.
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
  const day = useRef<HTMLInputElement>(null)
  const [isCopy, setIsCopy] = useState(false)
  const [repeated, setRepeated] = useState<Transaction>()
  const edited = isCopy ? undefined : transaction
  const change = edited === undefined ? create : update
  const refused = [...invalid, ...(change.failure?.fields ?? [])]

  const read = (data: FormData): Entry | undefined => {
    const { movement, invalid: found } = readMovement(data)
    setInvalid(found)
    return movement && { ...movement, date: readText(data, 'date') }
  }
  const submit = (data: FormData) => {
    const entry = read(data)
    if (entry !== undefined) {
      save(entry)
    }
  }
  const save = (entry: Entry) => {
    const finish = () => {
      choose(monthOf(entry.date)) // shows where the entry went
      onClose()
    }
    if (edited === undefined) {
      create.run({ key, entry }, finish)
    } else {
      update.run({ id: edited.id, entry }, finish)
    }
  }

  const copy = () => {
    setInvalid([]) // it was about the change of the original
    setIsCopy(true)
    day.current?.focus() // the button is gone, and the day is what a copy changes most
  }

  const repeat = (source: Transaction, form: HTMLFormElement | null) => {
    const typed = form === null ? source : read(new FormData(form))
    if (typed !== undefined) {
      setRepeated({ ...source, ...typed, date: typed.date || source.date })
    }
  }

  if (repeated !== undefined) {
    return <RecurringDialog source={repeated} categories={categories} onClose={onClose} />
  }
  return (
    <Dialog title={edited === undefined ? ENTRY_TEXTS.add : ENTRY_TEXTS.edit} onClose={onClose}>
      {isCopy && <p className={styles.note}>{ENTRY_TEXTS.copyNote}</p>}
      <Form
        onSubmit={submit}
        onCancel={onClose}
        isRunning={change.isRunning}
        failure={change.failure}
        action={
          edited !== undefined && (
            <>
              <Button onClick={copy}>{ENTRY_TEXTS.copy}</Button>
              {edited.installment === undefined && (
                <Button onClick={({ currentTarget }) => repeat(edited, currentTarget.form)}>
                  {COMMITMENT_TEXTS.repeat}
                </Button>
              )}
            </>
          )
        }
      >
        <EntryFields initial={transaction} categories={categories} invalid={refused}>
          <Field name="date" invalid={refused}>
            {(control) => (
              <input
                {...control}
                ref={day}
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
