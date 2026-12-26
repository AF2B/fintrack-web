import { useState } from 'react'

import { ACCOUNT_TEXTS } from '../../constants/accounts'
import { ENTRY_LIMITS } from '../../constants/entries'
import type { FieldName } from '../../constants/fields'
import {
  type Account,
  type Transfer,
  useCreateTransfer,
  useUpdateTransfer,
} from '../../hooks/useAccounts'
import { useRequestKey } from '../../hooks/useChange'
import { today } from '../../lib/format'
import { AmountField, readCents } from '../shared/AmountField'
import { Dialog } from '../shared/Dialog'
import { Field, Form, readText } from '../shared/Form'
import { optionName } from '../shared/optionName'

/** Statement of a card that a person is about to pay. */
export type Payment = { readonly to: string; readonly amountCents: number }

/**
 * Moves money between two accounts, or corrects a transfer.
 *
 * @param props.accounts - accounts in use, at least two
 * @param props.payment - card to pay, and how much; missing for any other transfer
 * @param props.transfer - transfer to correct; missing for a new one
 */
export function TransferDialog({
  accounts,
  payment,
  transfer,
  onClose,
}: {
  readonly accounts: readonly Account[]
  readonly payment?: Payment | undefined
  readonly transfer?: Transfer | undefined
  readonly onClose: () => void
}) {
  const to = transfer?.to ?? payment?.to ?? accounts[1]?.id
  const others = accounts.filter(({ id }) => id !== to)
  // A card is paid with money, and only rarely with another card.
  const usual = (others.find(({ card }) => card === undefined) ?? others[0])?.id
  const from = transfer?.from ?? usual
  const key = useRequestKey()
  const create = useCreateTransfer()
  const update = useUpdateTransfer()
  const change = transfer === undefined ? create : update
  const [invalid, setInvalid] = useState<readonly string[]>([])
  const refused = [...invalid, ...(change.failure?.fields ?? [])]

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
    if (transfer === undefined) {
      create.run({ key, input }, onClose)
    } else {
      update.run({ id: transfer.id, input }, onClose)
    }
  }

  return (
    <Dialog
      title={transfer === undefined ? ACCOUNT_TEXTS.transfer : ACCOUNT_TEXTS.editTransfer}
      onClose={onClose}
    >
      <Form
        onSubmit={submit}
        onCancel={onClose}
        isRunning={change.isRunning}
        failure={change.failure}
      >
        <Place name="from" accounts={accounts} initial={from} invalid={refused} />
        <Place name="to" accounts={accounts} initial={to} invalid={refused} />
        <AmountField
          name="amount_cents"
          initial={transfer?.amountCents ?? payment?.amountCents}
          invalid={refused}
        />
        <Field name="date" invalid={refused}>
          {(control) => (
            <input {...control} type="date" required defaultValue={transfer?.date ?? today()} />
          )}
        </Field>
        <Field name="note" invalid={refused}>
          {(control) => (
            <input {...control} maxLength={ENTRY_LIMITS.note} defaultValue={transfer?.note} />
          )}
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
              {optionName(account.name, account.removed)}
            </option>
          ))}
        </select>
      )}
    </Field>
  )
}
