import { getJson } from './client'
import { flag, list, record, text, whole } from './decode'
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
  /** False for a recurring entry that the month does not have yet. */
  readonly isRecorded: boolean
}

/** Expenses of the next days, and how many days these are. */
export type Upcoming = {
  readonly days: number
  readonly expenses: readonly UpcomingExpense[]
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
  }
}

function parseMonth(value: unknown): ForecastMonth {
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
    isRecorded: flag(source, 'recorded'),
  }
}
