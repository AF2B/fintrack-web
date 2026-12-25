import { getJson } from './client'
import { list, record, text } from './decode'

/** Months that a person can open, the most recent first. */
export type Months = {
  /** Month of today, where the server is. */
  readonly current: string
  readonly months: readonly string[]
}

/** Reads the months with entries, and the current one. */
export async function fetchMonths(signal: AbortSignal): Promise<Months> {
  const answer = record(await getJson('/months', signal), 'months')
  return { current: text(answer, 'current'), months: list(answer['months'], 'months', String) }
}
