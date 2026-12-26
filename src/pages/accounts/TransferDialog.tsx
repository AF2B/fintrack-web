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

/** Statement of a card that a person is about to pay. */
export type Payment = { readonly to: string; readonly amountCents: number }

/**
 * Moves money between two accounts.
 *
 * @param props.accounts - accounts in use, at least two
 * @param props.payment - card to pay, and how much; missing for any other transfer
 */
export function TransferDialog({
  accounts,
  payment,
  onClose,
}: {
  readonly accounts: readonly Account[]
  readonly payment?: Payment | undefined
  readonly onClose: () => void
}) {
  const to = payment?.to ?? accounts[1]?.id
  const others = accounts.filter(({ id }) => id !== to)
  // A card is paid with money, and only rarely with another card.
  const from = (others.find(({ card }) => card === undefined) ?? others[0])?.id
  const key = useRequestKey()
  const create = useCreateTransfer()
  const [invalid, setInvalid] = useState<readonly string[]>([])
  const refused = [...invalid, ...(create.failure?.fields ?? [])]

  const submit = (data: FormData) => {
    const amountCents = readCents(data, 'amount_cents')
    const route = { from: readText(data, 'from'), to: readText(data, 'to') }
    if (amountCents === undefined || amountCents === 0) {
      setInvalid(['amount_cents'])
      return
    }
    if (route.from === route.to) {
      setInvalid(['to'])
      return
    }
    setInvalid([])
    const input = {
      ...route,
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
        <Place name="from" accounts={accounts} initial={from} invalid={refused} />
        <Place name="to" accounts={accounts} initial={to} invalid={refused} />
        <AmountField name="amount_cents" initial={payment?.amountCents} invalid={refused} />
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
