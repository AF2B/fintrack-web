import { getJson, sendJson } from './client'
import { list, optional, record, text, whole } from './decode'
import {
  type Movement,
  movementBody,
  parseMovement,
  parseSummary,
  type Summary,
} from './transactions'

/** Movement that repeats on a day of every month. */
export type RecurringInput = Movement & {
  /** A shorter month uses its last day. */
  readonly day: number
}

/** Recurring entry that the ledger keeps. */
export type Recurring = RecurringInput & {
  readonly id: string
  /** Last month that has it, if any. */
  readonly lastMonth: string | undefined
}

/** Reads the recurring entries. */
export async function fetchRecurring(signal: AbortSignal): Promise<readonly Recurring[]> {
  return list(await getJson('/recurring', signal), 'recurring', parseRecurring)
}

/** Reads what the recurring entries add up to in a month. */
export async function fetchRecurringSummary(signal: AbortSignal): Promise<Summary> {
  return parseSummary(await getJson('/recurring/summary', signal))
}

/** Creates a recurring entry, from a recorded one or from nothing. */
export async function createRecurring(request: {
  readonly input: RecurringInput
  /** Entry that already is the one of its month. */
  readonly source: string | undefined
}): Promise<void> {
  const { input, source } = request
  await sendJson('POST', '/recurring', {
    ...toBody(input),
    ...(source !== undefined && { source }),
  })
}

/** Changes a recurring entry. The entries it already created stay the same. */
export async function updateRecurring(change: {
  readonly id: string
  readonly input: RecurringInput
}): Promise<void> {
  await sendJson('PUT', `/recurring/${change.id}`, toBody(change.input))
}

/** Deletes a recurring entry. The entries it already created stay. */
export async function deleteRecurring(id: string): Promise<void> {
  await sendJson('DELETE', `/recurring/${id}`)
}

/**
 * Creates the entries of a month. One that the month already has is skipped.
 *
 * @param target.id - a single recurring entry; missing for all
 * @returns how many entries were created
 */
export async function applyRecurring(target: {
  readonly month: string
  readonly id?: string
}): Promise<number> {
  const scope = target.id === undefined ? '' : `/${target.id}`
  const answer = await sendJson('POST', `/recurring${scope}/apply?month=${target.month}`)
  return whole(record(answer, 'applied'), 'created')
}

function toBody(input: RecurringInput) {
  return { ...movementBody(input), day: input.day }
}

function parseRecurring(value: unknown): Recurring {
  const source = record(value, 'recurring')
  return {
    ...parseMovement(source),
    id: text(source, 'id'),
    day: whole(source, 'day'),
    lastMonth: optional(source, 'last_month', text),
  }
}
