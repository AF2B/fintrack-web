import { useState } from 'react'

import { COUPON_TEXTS } from '../../constants/coupons'
import { ENTRY_LIMITS } from '../../constants/entries'
import { useAccounts } from '../../hooks/useAccounts'
import type { Category } from '../../hooks/useCategories'
import { useRequestKey } from '../../hooks/useChange'
import {
  type CouponDestination,
  type ReviewedCoupon,
  useRecordCoupon,
} from '../../hooks/useCoupons'
import { useMonthChoice } from '../../hooks/useMonth'
import type { Entry } from '../../hooks/useTransactions'
import { formatDate, monthOf } from '../../lib/format'
import { selectableCategories } from '../shared/categoryLabel'
import { EntryFields } from '../shared/EntryFields'
import { Field, Form, readText } from '../shared/Form'
import { readMovement } from '../shared/readMovement'

/** Option that records a new entry. */
const NEW_ENTRY = ''

/** Chooses where the items go: to an expense that already is there, or to a new one. */
export function CouponForm({
  reviewed: { coupon, similar, category },
  categories,
  onClose,
}: {
  readonly reviewed: ReviewedCoupon
  readonly categories: readonly Category[]
  readonly onClose: () => void
}) {
  const key = useRequestKey()
  const record = useRecordCoupon()
  const choose = useMonthChoice((state) => state.choose)
  const [invalid, setInvalid] = useState<readonly string[]>([])
  const [chosen, setChosen] = useState(similar[0]?.id ?? NEW_ENTRY)
  const refused = [...invalid, ...(record.failure?.fields ?? [])]
  const existing = record.created ?? similar.find(({ id }) => id === chosen)

  const save = (destination: CouponDestination) =>
    record.run({ coupon, destination }, () => {
      choose(monthOf(destination.entry.date)) // shows where the coupon went
      onClose()
    })
  const submit = (data: FormData) => {
    if (existing !== undefined) {
      save({ kind: 'existing', entry: existing })
      return
    }
    const { movement, invalid: found } = readMovement(data)
    setInvalid(found)
    if (movement !== undefined) {
      save({ kind: 'new', key, entry: { ...movement, date: readText(data, 'date') } })
    }
  }

  const initial: Entry = {
    description: coupon.store.slice(0, ENTRY_LIMITS.description),
    category: category ?? selectableCategories(categories)[0]?.id ?? '',
    direction: 'saida',
    amountCents: coupon.totalCents,
    date: coupon.date,
    note: '',
    account: '',
  }
  return (
    <Form
      onSubmit={submit}
      onCancel={onClose}
      isRunning={record.isRunning}
      failure={record.failure}
      submitLabel={COUPON_TEXTS.save}
    >
      {record.created !== undefined && <p>{COUPON_TEXTS.itemsLeft}</p>}
      {record.created === undefined && similar.length > 0 && (
        <EntryChoice similar={similar} chosen={chosen} onChoose={setChosen} />
      )}
      {existing === undefined && (
        <EntryFields initial={initial} categories={categories} invalid={refused}>
          <Field name="date" invalid={refused}>
            {(control) => <input {...control} type="date" required defaultValue={initial.date} />}
          </Field>
        </EntryFields>
      )}
    </Form>
  )
}

function EntryChoice({
  similar,
  chosen,
  onChoose,
}: {
  readonly similar: ReviewedCoupon['similar']
  readonly chosen: string
  readonly onChoose: (id: string) => void
}) {
  const accounts = useAccounts()
  const nameOf = (id: string) =>
    accounts.status === 'success' ? (accounts.data.find((one) => one.id === id)?.name ?? '') : ''
  return (
    <Field
      name="transaction"
      note={chosen === NEW_ENTRY ? undefined : COUPON_TEXTS.similarNote}
      invalid={[]}
    >
      {(control) => (
        <select {...control} value={chosen} onChange={(event) => onChoose(event.target.value)}>
          {similar.map(({ id, description, date, account }) => (
            <option key={id} value={id}>
              {COUPON_TEXTS.entryOption(description, formatDate(date), nameOf(account))}
            </option>
          ))}
          <option value={NEW_ENTRY}>{COUPON_TEXTS.newEntry}</option>
        </select>
      )}
    </Field>
  )
}
