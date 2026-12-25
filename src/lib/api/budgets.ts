import { getJson, sendJson } from './client'
import { list, oneOf, record, text, whole } from './decode'

const BUDGET_STATUSES = ['none', 'ok', 'warning', 'over'] as const

/** How much of a budget is gone. `none` means that there is no budget. */
export type BudgetStatus = (typeof BUDGET_STATUSES)[number]

/** Limit of a category in a month, and what was spent. */
export type Budget = {
  readonly category: { readonly id: string; readonly label: string; readonly icon: string }
  readonly limitCents: number
  readonly spentCents: number
  /** Negative once the limit is passed. */
  readonly remainingCents: number
  readonly usedBp: number
  readonly status: BudgetStatus
}

/** Limit that a person chooses. */
export type BudgetLimit = {
  readonly month: string
  readonly category: string
  /** Zero removes the budget. */
  readonly limitCents: number
}

/** Reads the budget of every category in a month. */
export async function fetchBudgets(month: string, signal: AbortSignal): Promise<readonly Budget[]> {
  const source = record(await getJson(`/budgets/${month}`, signal), 'budgets')
  return list(source['budgets'], 'budgets', parseBudget)
}

/** Chooses the limit of a category in a month. */
export async function setBudget({ month, category, limitCents }: BudgetLimit): Promise<void> {
  await sendJson('PUT', `/budgets/${month}/${category}`, { limit_cents: limitCents })
}

/** Gives a month the limits of the last month before it that has any. */
export async function copyBudgets(month: string): Promise<void> {
  await sendJson('POST', `/budgets/${month}/copy`)
}

function parseBudget(value: unknown): Budget {
  const source = record(value, 'budget')
  const category = record(source['category'], 'category')
  return {
    category: {
      id: text(category, 'id'),
      label: text(category, 'label'),
      icon: text(category, 'icon'),
    },
    limitCents: whole(source, 'limit_cents'),
    spentCents: whole(source, 'spent_cents'),
    remainingCents: whole(source, 'remaining_cents'),
    usedBp: whole(source, 'used_bp'),
    status: oneOf(source, 'status', BUDGET_STATUSES),
  }
}
