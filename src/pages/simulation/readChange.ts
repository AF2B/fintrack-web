import type { Plan } from '../../hooks/useInstallments'
import type { Recurring } from '../../hooks/useRecurring'
import type { Change } from '../../hooks/useSimulation'
import { DIRECTIONS } from '../../hooks/useTransactions'
import { monthOf, today } from '../../lib/format'
import { readCents } from '../shared/AmountField'
import { readText } from '../shared/Form'

/** Change that was typed, or the fields that must change first. */
export type TypedChange =
  | { readonly change: Change; readonly label: string }
  | { readonly change: undefined; readonly invalid: readonly string[] }

/** Reads something to buy. */
export function readPurchase(data: FormData): TypedChange {
  const amountCents = readCents(data, 'amount_cents')
  if (!isPositive(amountCents)) {
    return refused('amount_cents')
  }
  return {
    label: readText(data, 'description'),
    change: {
      kind: 'purchase',
      amountCents,
      installments: Number(readText(data, 'installments')),
      date: readText(data, 'date'),
      account: readText(data, 'account'),
    },
  }
}

/** Reads money that starts to come in or to go out every month. */
export function readMonthly(data: FormData): TypedChange {
  const amountCents = readCents(data, 'amount_cents')
  const direction = DIRECTIONS.find((code) => code === readText(data, 'direction'))
  const from = readText(data, 'first_month')
  const until = readText(data, 'last_month')
  if (!isPositive(amountCents)) {
    return refused('amount_cents')
  }
  if (direction === undefined) {
    return refused('direction')
  }
  if (from < monthOf(today())) {
    return refused('first_month')
  }
  if (until !== '' && until < from) {
    return refused('last_month')
  }
  return {
    label: readText(data, 'description'),
    change: {
      kind: 'monthly',
      direction,
      amountCents,
      from,
      until: until === '' ? undefined : until,
    },
  }
}

/** Reads another amount for a recurring entry. An empty one ends it. */
export function readRecurringChange(data: FormData, entries: readonly Recurring[]): TypedChange {
  const entry = entries.find(({ id }) => id === readText(data, 'recurring'))
  const amountCents = readCents(data, 'amount_cents')
  if (entry === undefined) {
    return refused('recurring')
  }
  if (amountCents === undefined) {
    return refused('amount_cents')
  }
  return {
    label: entry.description,
    change: {
      kind: 'recurring',
      recurringId: entry.id,
      amountCents,
      from: readText(data, 'first_month'),
    },
  }
}

/** Reads what is asked today for the rest of a plan. */
export function readSettlement(data: FormData, plans: readonly Plan[]): TypedChange {
  const plan = plans.find(({ id }) => id === readText(data, 'plan'))
  const amountCents = readCents(data, 'amount_cents')
  if (plan === undefined) {
    return refused('plan')
  }
  if (!isPositive(amountCents)) {
    return refused('amount_cents')
  }
  return { label: plan.description, change: { kind: 'settlement', planId: plan.id, amountCents } }
}

function isPositive(cents: number | undefined): cents is number {
  return cents !== undefined && cents > 0
}

function refused(field: string): TypedChange {
  return { change: undefined, invalid: [field] }
}
