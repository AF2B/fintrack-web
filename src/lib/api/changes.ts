import { getJson } from './client'
import { list, optional, record, text, whole } from './decode'

/** A total in a month and in the one before. */
export type Change = {
  readonly totalCents: number
  readonly previousCents: number
  /** Negative when the total got smaller. */
  readonly differenceCents: number
}

/** How the expenses of a month changed since the month before. */
export type Changes = {
  readonly previousMonth: string
  /** Last day that counts in both months. Absent when they count whole. */
  readonly until: string | undefined
  readonly expense: Change
  /** Only what changed, the largest change first. */
  readonly categories: readonly (Change & { readonly category: string })[]
}

/** Compares the expenses of a month with the ones of the month before. */
export async function fetchChanges(month: string, signal: AbortSignal): Promise<Changes> {
  const source = record(await getJson(`/months/${month}/changes`, signal), 'changes')
  return {
    previousMonth: text(source, 'previous_month'),
    until: optional(source, 'until', text),
    expense: parseChange(source['expense']),
    categories: list(source['categories'], 'categories', (value) => ({
      ...parseChange(value),
      category: text(record(value, 'category'), 'category'),
    })),
  }
}

function parseChange(value: unknown): Change {
  const source = record(value, 'change')
  return {
    totalCents: whole(source, 'total_cents'),
    previousCents: whole(source, 'previous_cents'),
    differenceCents: whole(source, 'difference_cents'),
  }
}
