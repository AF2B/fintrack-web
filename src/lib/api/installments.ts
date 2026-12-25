import { getJson, sendJson } from './client'
import { list, record, text, whole, optional } from './decode'
import { type Entry, entryBody } from './transactions'

/** Purchase split over months, with something still to pay. */
export type Plan = {
  readonly id: string
  readonly description: string
  readonly category: string
  readonly totalCents: number
  readonly count: number
  readonly paidCount: number
  readonly remainingCount: number
  readonly remainingCents: number
  readonly nextMonth: string
  readonly nextAmountCents: number
  /** Account of the next installment. An empty text is no account. */
  readonly account: string
}

/** Every open plan, and what they add up to. */
export type Plans = {
  readonly plans: readonly Plan[]
  readonly committedCents: number
  /** What is due in the next `soonMonths` months. */
  readonly committedSoonCents: number
  readonly soonMonths: number
}

/** Purchase to split, starting on the date of the entry. */
export type Purchase = {
  /** Names the request: sending it again creates nothing. */
  readonly key: string
  readonly entry: Entry
  readonly installments: number
}

/** Reads the open plans. */
export async function fetchPlans(signal: AbortSignal): Promise<Plans> {
  const source = record(await getJson('/installment-plans', signal), 'plans')
  return {
    plans: list(source['plans'], 'plans', parsePlan),
    committedCents: whole(source, 'committed_cents'),
    committedSoonCents: whole(source, 'committed_soon_cents'),
    soonMonths: whole(source, 'soon_months'),
  }
}

/** Splits a purchase over months. */
export async function createPlan({ key, entry, installments }: Purchase): Promise<void> {
  await sendJson('POST', '/installment-plans', { ...entryBody(entry), installments }, key)
}

/** Pays today everything that is left of a plan. */
export async function settlePlan(id: string): Promise<void> {
  await sendJson('POST', `/installment-plans/${id}/settle`)
}

/**
 * Pays today the next installment of a plan.
 *
 * @param plan - plan as it is on the screen: the server refuses when it has another
 * number of installments left, so trying again never pays a second one
 */
export async function anticipatePlan(plan: Pick<Plan, 'id' | 'remainingCount'>): Promise<void> {
  await sendJson(
    'POST',
    `/installment-plans/${plan.id}/anticipate?remaining=${plan.remainingCount}`,
  )
}

/** Deletes a plan, with its installments. */
export async function deletePlan(id: string): Promise<void> {
  await sendJson('DELETE', `/installment-plans/${id}`)
}

function parsePlan(value: unknown): Plan {
  const source = record(value, 'plan')
  return {
    id: text(source, 'id'),
    description: text(source, 'description'),
    category: text(source, 'category'),
    totalCents: whole(source, 'total_cents'),
    count: whole(source, 'count'),
    paidCount: whole(source, 'paid_count'),
    remainingCount: whole(source, 'remaining_count'),
    remainingCents: whole(source, 'remaining_cents'),
    nextMonth: text(source, 'next_month'),
    nextAmountCents: whole(source, 'next_amount_cents'),
    account: optional(source, 'account', text) ?? '',
  }
}
