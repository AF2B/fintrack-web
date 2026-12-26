import { sendJson } from './client'
import { list, optional, record, text, whole } from './decode'
import { type ForecastMonth, parseMonth } from './forecast'
import type { Direction } from './transactions'

/** Something to buy, at once or in monthly installments. */
export type PurchaseChange = {
  readonly kind: 'purchase'
  readonly amountCents: number
  readonly installments: number
  readonly date: string
  /** An empty text is no account. */
  readonly account: string
}

/** Money that starts to come in or to go out every month. */
export type MonthlyChange = {
  readonly kind: 'monthly'
  readonly direction: Direction
  readonly amountCents: number
  readonly from: string
  /** Last month, if any. */
  readonly until: string | undefined
}

/** Another amount for a recurring entry: zero ends it. */
export type RecurringChange = {
  readonly kind: 'recurring'
  readonly recurringId: string
  readonly amountCents: number
  readonly from: string
}

/** Plan paid today, for what is asked for it. */
export type SettlementChange = {
  readonly kind: 'settlement'
  readonly planId: string
  readonly amountCents: number
}

/** What a person thinks of doing. */
export type Change = PurchaseChange | MonthlyChange | RecurringChange | SettlementChange

/** Kind of a change. */
export type ChangeKind = Change['kind']

/** List of the scenario that has each kind of change. */
const LISTS = {
  purchase: 'purchases',
  monthly: 'monthly',
  recurring: 'recurring',
  settlement: 'settlements',
} as const satisfies Record<ChangeKind, string>

/** Changes to look at, and for how long. */
export type Scenario = {
  readonly months: number
  /** Daily spending of a month, or `undefined` for the usual one. */
  readonly livingCents: number | undefined
  readonly changes: readonly Change[]
}

/** Balance of the next months, and what it says. */
export type Outlook = {
  readonly months: readonly ForecastMonth[]
  /** What is left of each month. */
  readonly averageCents: number
  readonly lowestCents: number
  /** First month that ends below zero, if any. */
  readonly negativeMonth: string | undefined
}

/** Statement of a card that the purchases make larger. */
export type CardOutlook = {
  readonly account: string
  readonly name: string
  readonly dueOn: string
  readonly currentCents: number
  readonly changedCents: number
}

/** What goes on, compared with what would happen. */
export type Simulation = {
  readonly livingCents: number
  readonly current: Outlook
  readonly changed: Outlook
  readonly cards: readonly CardOutlook[]
}

/** Compares the next months with a scenario. The ledger records nothing. */
export async function simulate(scenario: Scenario): Promise<Simulation> {
  const source = record(
    await sendJson('POST', '/months/simulation', toBody(scenario)),
    'simulation',
  )
  return {
    livingCents: whole(source, 'living_cents'),
    current: parseOutlook(source['current']),
    changed: parseOutlook(source['changed']),
    cards: list(source['cards'], 'cards', parseCard),
  }
}

/** Names each change as the ledger does when it refuses one, such as `purchases[0]`. */
export function changeFields(changes: readonly Change[]): readonly string[] {
  return changes.map(({ kind }, index) => {
    const place = ofKind(changes.slice(0, index), kind).length
    return `${LISTS[kind]}[${place}]`
  })
}

function toBody({ months, livingCents, changes }: Scenario) {
  return {
    months,
    living_cents: livingCents,
    purchases: ofKind(changes, 'purchase').map(({ amountCents, installments, date, account }) => ({
      amount_cents: amountCents,
      installments,
      date,
      account: account === '' ? undefined : account,
    })),
    monthly: ofKind(changes, 'monthly').map(({ direction, amountCents, from, until }) => ({
      direction,
      amount_cents: amountCents,
      from,
      until,
    })),
    recurring: ofKind(changes, 'recurring').map(({ recurringId, amountCents, from }) => ({
      id: recurringId,
      amount_cents: amountCents,
      from,
    })),
    settlements: ofKind(changes, 'settlement').map(({ planId, amountCents }) => ({
      plan_id: planId,
      amount_cents: amountCents,
    })),
  }
}

function ofKind<K extends ChangeKind>(
  changes: readonly Change[],
  kind: K,
): readonly Extract<Change, { kind: K }>[] {
  return changes.filter((change): change is Extract<Change, { kind: K }> => change.kind === kind)
}

function parseOutlook(value: unknown): Outlook {
  const source = record(value, 'outlook')
  return {
    months: list(source['months'], 'months', parseMonth),
    averageCents: whole(source, 'average_cents'),
    lowestCents: whole(source, 'lowest_cents'),
    negativeMonth: optional(source, 'negative_month', text),
  }
}

function parseCard(value: unknown): CardOutlook {
  const source = record(value, 'card')
  return {
    account: text(source, 'account'),
    name: text(source, 'name'),
    dueOn: text(source, 'due_on'),
    currentCents: whole(source, 'current_cents'),
    changedCents: whole(source, 'changed_cents'),
  }
}
