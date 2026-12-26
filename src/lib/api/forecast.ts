import { getJson } from './client'
import { flag, list, optional, record, text, whole } from './decode'
import { parseSummary, type Summary } from './transactions'

/** Month of a forecast. */
export type ForecastMonth = {
  readonly month: string
  readonly summary: Summary
  /** Balance that the month ends with. */
  readonly accumulatedCents: number
}

/** Expense of the next days. */
export type UpcomingExpense = {
  readonly description: string
  readonly date: string
  readonly amountCents: number
  /** Where the money comes from. An empty text is no account. */
  readonly account: string
  /** False for a recurring entry that the month does not have yet. */
  readonly isRecorded: boolean
}

/** Statement of a credit card that still needs money. */
export type StatementDue = {
  readonly account: string
  readonly name: string
  readonly dueOn: string
  readonly remainingCents: number
  /** The due day has passed, and it was not paid. */
  readonly isOverdue: boolean
}

/** What there is to pay in the next days, and how many days these are. */
export type Upcoming = {
  readonly days: number
  /** Without the purchases of a card: only its statement is paid. */
  readonly expenses: readonly UpcomingExpense[]
  readonly statements: readonly StatementDue[]
}

/** Reads the balance of the next months. */
export async function fetchForecast(signal: AbortSignal): Promise<readonly ForecastMonth[]> {
  const source = record(await getJson('/months/forecast', signal), 'forecast')
  return list(source['months'], 'months', parseMonth)
}

/** Reads the expenses of the next days. */
export async function fetchUpcoming(signal: AbortSignal): Promise<Upcoming> {
  const source = record(await getJson('/transactions/upcoming', signal), 'upcoming')
  return {
    days: whole(source, 'days'),
    expenses: list(source['expenses'], 'expenses', parseExpense),
    statements: list(source['statements'] ?? [], 'statements', parseStatement),
  }
}

/** Reads a month of a forecast. */
export function parseMonth(value: unknown): ForecastMonth {
  const source = record(value, 'month')
  return {
    month: text(source, 'month'),
    summary: parseSummary(source['summary']),
    accumulatedCents: whole(source, 'accumulated_cents'),
  }
}

function parseExpense(value: unknown): UpcomingExpense {
  const source = record(value, 'expense')
  return {
    description: text(source, 'description'),
    date: text(source, 'date'),
    amountCents: whole(source, 'amount_cents'),
    account: optional(source, 'account', text) ?? '',
    isRecorded: flag(source, 'recorded'),
  }
}

function parseStatement(value: unknown): StatementDue {
  const source = record(value, 'statement')
  return {
    account: text(source, 'account'),
    name: text(source, 'name'),
    dueOn: text(source, 'due_on'),
    remainingCents: whole(source, 'remaining_cents'),
    isOverdue: optional(source, 'overdue', flag) ?? false,
  }
}
