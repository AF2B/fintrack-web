import { useState } from 'react'

import { ACCOUNT_LIMITS, ACCOUNT_TEXTS } from '../../constants/accounts'
import { DAY_LIMITS } from '../../constants/commitments'
import type { FieldName } from '../../constants/fields'
import { type Account, useCreateAccount, useUpdateAccount } from '../../hooks/useAccounts'
import { parseCents, toAmountText } from '../../lib/format'
import { Dialog } from '../shared/Dialog'
import { Field, Form, readText } from '../shared/Form'

const MINUS = /^[-−]\s*/

/**
 * Creates an account, or changes one.
 *
 * @param props.account - what to change; undefined for a new one
 */
export function AccountDialog({
  account,
  onClose,
}: {
  readonly account: Account | undefined
  readonly onClose: () => void
}) {
  const create = useCreateAccount()
  const update = useUpdateAccount()
  const [invalid, setInvalid] = useState<readonly string[]>([])
  const [isCard, setIsCard] = useState(account?.card !== undefined)
  const change = account === undefined ? create : update
  const refused = [...invalid, ...(change.failure?.fields ?? [])]

  const submit = (data: FormData) => {
    const initialCents = readSignedCents(readText(data, 'initial_cents'))
    setInvalid(initialCents === undefined ? ['initial_cents'] : [])
    if (initialCents === undefined) {
      return
    }
    const card = isCard
      ? {
          closingDay: Number(readText(data, 'closing_day')),
          dueDay: Number(readText(data, 'due_day')),
        }
      : undefined
    const input = { name: readText(data, 'name'), initialCents, card }
    if (account === undefined) {
      create.run(input, onClose)
    } else {
      update.run({ id: account.id, input }, onClose)
    }
  }

  return (
    <Dialog
      title={account === undefined ? ACCOUNT_TEXTS.add : ACCOUNT_TEXTS.edit}
      onClose={onClose}
    >
      <Form
        onSubmit={submit}
        onCancel={onClose}
        isRunning={change.isRunning}
        failure={change.failure}
      >
        <Field name="name" invalid={refused}>
          {(control) => (
            <input
              {...control}
              required
              maxLength={ACCOUNT_LIMITS.name}
              defaultValue={account?.name}
            />
          )}
        </Field>
        <Field name="initial_cents" invalid={refused}>
          {(control) => (
            <input
              {...control}
              autoComplete="off"
              placeholder={ACCOUNT_TEXTS.initialHint}
              defaultValue={account === undefined ? '' : toAmountText(account.initialCents)}
            />
          )}
        </Field>
        <label>
          <input
            type="checkbox"
            checked={isCard}
            onChange={(event) => setIsCard(event.target.checked)}
          />{' '}
          {ACCOUNT_TEXTS.isCard}
        </label>
        {isCard && (
          <>
            <DayField name="closing_day" initial={account?.card?.closingDay} invalid={refused} />
            <DayField name="due_day" initial={account?.card?.dueDay} invalid={refused} />
          </>
        )}
      </Form>
    </Dialog>
  )
}

function DayField({
  name,
  initial,
  invalid,
}: {
  readonly name: FieldName
  readonly initial: number | undefined
  readonly invalid: readonly string[]
}) {
  return (
    <Field name={name} invalid={invalid}>
      {(control) => (
        <input
          {...control}
          type="number"
          required
          min={DAY_LIMITS.min}
          max={DAY_LIMITS.max}
          defaultValue={initial}
        />
      )}
    </Field>
  )
}

/** Reads an amount that may be owed. An empty text is zero. */
function readSignedCents(typed: string): number | undefined {
  if (typed === '') {
    return 0
  }
  const cents = parseCents(typed.replace(MINUS, ''))
  return cents !== undefined && cents !== 0 && MINUS.test(typed) ? -cents : cents
}
