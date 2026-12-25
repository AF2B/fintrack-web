import { useState } from 'react'

import { ACCOUNT_TEXTS } from '../../constants/accounts'
import { ENTRY_LIMITS } from '../../constants/entries'
import type { FieldName } from '../../constants/fields'
import { type Account, useCreateTransfer } from '../../hooks/useAccounts'
import { useRequestKey } from '../../hooks/useChange'
import { today } from '../../lib/format'
import { AmountField, readCents } from '../shared/AmountField'
import { Dialog } from '../shared/Dialog'
import { Field, Form, readText } from '../shared/Form'

/**
 * Moves money between two accounts.
 *
 * @param props.accounts - accounts in use, at least two
 */
export function TransferDialog({
  accounts,
  onClose,
}: {
  readonly accounts: readonly Account[]
  readonly onClose: () => void
}) {
  const key = useRequestKey()
  const create = useCreateTransfer()
  const [invalid, setInvalid] = useState<readonly string[]>([])
  const refused = [...invalid, ...(create.failure?.fields ?? [])]

  const submit = (data: FormData) => {
    const amountCents = readCents(data, 'amount_cents')
    const from = readText(data, 'from')
    const to = readText(data, 'to')
    if (amountCents === undefined || amountCents === 0) {
      setInvalid(['amount_cents'])
      return
    }
    if (from === to) {
      setInvalid(['to'])
      return
    }
    setInvalid([])
    const input = {
      from,
      to,
      amountCents,
      date: readText(data, 'date'),
      note: readText(data, 'note'),
    }
    create.run({ key, input }, onClose)
  }

  return (
    <Dialog title={ACCOUNT_TEXTS.transfer} onClose={onClose}>
      <Form
        onSubmit={submit}
        onCancel={onClose}
        isRunning={create.isRunning}
        failure={create.failure}
      >
        <Place name="from" accounts={accounts} initial={accounts[0]?.id} invalid={refused} />
        <Place name="to" accounts={accounts} initial={accounts[1]?.id} invalid={refused} />
        <AmountField name="amount_cents" initial={undefined} invalid={refused} />
        <Field name="date" invalid={refused}>
          {(control) => <input {...control} type="date" required defaultValue={today()} />}
        </Field>
        <Field name="note" invalid={refused}>
          {(control) => <input {...control} maxLength={ENTRY_LIMITS.note} />}
        </Field>
      </Form>
    </Dialog>
  )
}

function Place({
  name,
  accounts,
  initial,
  invalid,
}: {
  readonly name: FieldName
  readonly accounts: readonly Account[]
  readonly initial: string | undefined
  readonly invalid: readonly string[]
}) {
  return (
    <Field name={name} invalid={invalid}>
      {(control) => (
        <select {...control} defaultValue={initial}>
          {accounts.map((account) => (
            <option key={account.id} value={account.id}>
              {account.name}
            </option>
          ))}
        </select>
      )}
    </Field>
  )
}
