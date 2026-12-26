import { type ReactNode, useState } from 'react'

import { DIRECTION_LABELS } from '../../constants/entries'
import { INSTALLMENT_LIMITS } from '../../constants/commitments'
import type { FieldName } from '../../constants/fields'
import { GOAL_TEXTS } from '../../constants/goals'
import { CHANGE_LABELS, CHANGE_LIMITS, SIMULATION_TEXTS } from '../../constants/simulation'
import { usePlans } from '../../hooks/useInstallments'
import { useRecurring } from '../../hooks/useRecurring'
import { type ChangeKind, useScenario } from '../../hooks/useSimulation'
import { DIRECTIONS } from '../../hooks/useTransactions'
import { formatCents, monthOf, today } from '../../lib/format'
import { AccountField } from '../shared/AccountField'
import { AmountField } from '../shared/AmountField'
import { Dialog } from '../shared/Dialog'
import { Field, Form } from '../shared/Form'
import { Loaded } from '../shared/Loaded'
import {
  readMonthly,
  readPurchase,
  readRecurringChange,
  readSettlement,
  type TypedChange,
} from './readChange'

type FormProps = { readonly onClose: () => void }

/** Adds a change of one kind to the scenario. */
export function ChangeDialog({ kind, onClose }: FormProps & { readonly kind: ChangeKind }) {
  return (
    <Dialog title={CHANGE_LABELS[kind]} onClose={onClose}>
      <FieldsOf kind={kind} onClose={onClose} />
    </Dialog>
  )
}

function FieldsOf({ kind, onClose }: FormProps & { readonly kind: ChangeKind }) {
  switch (kind) {
    case 'purchase':
      return <PurchaseForm onClose={onClose} />
    case 'monthly':
      return <MonthlyForm onClose={onClose} />
    case 'recurring':
      return <RecurringForm onClose={onClose} />
    case 'settlement':
      return <SettlementForm onClose={onClose} />
    default:
      return kind satisfies never
  }
}

function PurchaseForm({ onClose }: FormProps) {
  return (
    <ChangeForm read={readPurchase} onClose={onClose}>
      {(invalid) => (
        <>
          <LabelField invalid={invalid} />
          <AmountField name="amount_cents" initial={undefined} invalid={invalid} />
          <Field name="installments" note={SIMULATION_TEXTS.installmentsNote} invalid={invalid}>
            {(control) => (
              <input
                {...control}
                type="number"
                required
                min={1}
                max={INSTALLMENT_LIMITS.max}
                defaultValue={1}
              />
            )}
          </Field>
          <Field name="date" invalid={invalid}>
            {(control) => (
              <input {...control} type="date" required min={today()} defaultValue={today()} />
            )}
          </Field>
          <AccountField initial="" invalid={invalid} />
        </>
      )}
    </ChangeForm>
  )
}

function MonthlyForm({ onClose }: FormProps) {
  return (
    <ChangeForm read={readMonthly} onClose={onClose}>
      {(invalid) => (
        <>
          <LabelField invalid={invalid} />
          <Field name="direction" invalid={invalid}>
            {(control) => (
              <select {...control}>
                {DIRECTIONS.map((code) => (
                  <option key={code} value={code}>
                    {DIRECTION_LABELS[code]}
                  </option>
                ))}
              </select>
            )}
          </Field>
          <AmountField name="amount_cents" initial={undefined} invalid={invalid} />
          <MonthField name="first_month" initial={monthOf(today())} invalid={invalid} />
          <MonthField name="last_month" note={SIMULATION_TEXTS.endsNote} invalid={invalid} />
        </>
      )}
    </ChangeForm>
  )
}

function RecurringForm({ onClose }: FormProps) {
  const recurring = useRecurring()
  return (
    <Loaded remote={recurring}>
      {(entries) =>
        entries.length === 0 ? (
          <p>{SIMULATION_TEXTS.noRecurring}</p>
        ) : (
          <ChangeForm read={(data) => readRecurringChange(data, entries)} onClose={onClose}>
            {(invalid) => (
              <>
                <Field name="recurring" invalid={invalid}>
                  {(control) => (
                    <select {...control}>
                      {entries.map(({ id, description, amountCents }) => (
                        <option key={id} value={id}>
                          {`${description} · ${formatCents(amountCents)}`}
                        </option>
                      ))}
                    </select>
                  )}
                </Field>
                <AmountField
                  name="amount_cents"
                  label={SIMULATION_TEXTS.newAmount}
                  note={SIMULATION_TEXTS.endNote}
                  initial={undefined}
                  optional
                  invalid={invalid}
                />
                <MonthField name="first_month" initial={monthOf(today())} invalid={invalid} />
              </>
            )}
          </ChangeForm>
        )
      }
    </Loaded>
  )
}

function SettlementForm({ onClose }: FormProps) {
  const open = usePlans()
  return (
    <Loaded remote={open}>
      {({ plans }) =>
        plans.length === 0 ? (
          <p>{SIMULATION_TEXTS.noPlans}</p>
        ) : (
          <ChangeForm read={(data) => readSettlement(data, plans)} onClose={onClose}>
            {(invalid) => (
              <>
                <Field name="plan" invalid={invalid}>
                  {(control) => (
                    <select {...control}>
                      {plans.map(({ id, description, remainingCents }) => (
                        <option key={id} value={id}>
                          {SIMULATION_TEXTS.planOption(description, formatCents(remainingCents))}
                        </option>
                      ))}
                    </select>
                  )}
                </Field>
                <AmountField
                  name="amount_cents"
                  label={SIMULATION_TEXTS.settlementAmount}
                  note={SIMULATION_TEXTS.settlementNote}
                  initial={undefined}
                  invalid={invalid}
                />
              </>
            )}
          </ChangeForm>
        )
      }
    </Loaded>
  )
}

/** Keeps the refused fields, and adds the change once there is none. */
function ChangeForm({
  read,
  onClose,
  children,
}: FormProps & {
  readonly read: (data: FormData) => TypedChange
  readonly children: (invalid: readonly string[]) => ReactNode
}) {
  const add = useScenario((state) => state.add)
  const [invalid, setInvalid] = useState<readonly string[]>([])

  const submit = (data: FormData) => {
    const typed = read(data)
    if (typed.change === undefined) {
      setInvalid(typed.invalid)
      return
    }
    add(typed.label, typed.change)
    onClose()
  }

  return (
    <Form
      onSubmit={submit}
      onCancel={onClose}
      isRunning={false}
      failure={undefined}
      submitLabel={SIMULATION_TEXTS.add}
    >
      {children(invalid)}
    </Form>
  )
}

function LabelField({ invalid }: { readonly invalid: readonly string[] }) {
  return (
    <Field name="description" invalid={invalid}>
      {(control) => <input {...control} required maxLength={CHANGE_LIMITS.label} />}
    </Field>
  )
}

/** A month without an initial value may stay empty. */
function MonthField({
  name,
  initial,
  note,
  invalid,
}: {
  readonly name: FieldName
  readonly initial?: string
  readonly note?: string
  readonly invalid: readonly string[]
}) {
  return (
    <Field name={name} note={note} invalid={invalid}>
      {(control) => (
        <input
          {...control}
          type="month"
          required={initial !== undefined}
          pattern="\d{4}-\d{2}"
          placeholder={GOAL_TEXTS.deadlineHint}
          defaultValue={initial}
        />
      )}
    </Field>
  )
}
