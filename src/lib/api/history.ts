import { getJson, sendJson } from './client'
import { list, oneOf, optional, record, text, whole } from './decode'
import { parseSpending, parseSummary, type Spent, type Summary } from './transactions'

/** Name of the field that carries the files. */
const FILES_FIELD = 'files'

const ORIGINS = ['fechamento', 'importacao'] as const

/** How something got into the history: a closed month, or an imported file. */
export type ArchiveOrigin = (typeof ORIGINS)[number]

/** Closed month, or imported file. */
export type Archive = {
  readonly id: string
  readonly name: string
  readonly origin: ArchiveOrigin
  /** Only a closed month has one. */
  readonly month: string | undefined
  readonly registeredOn: string
  readonly summary: Summary
  readonly count: number
}

/** Month of the comparison. */
export type MonthHistory = {
  readonly month: string
  readonly summary: Summary
  readonly spending: readonly Spent[]
  /** Balance since the first month. */
  readonly accumulatedCents: number
}

/** Everything that a person archived. */
export type History = {
  readonly archives: readonly Archive[]
  readonly months: readonly MonthHistory[]
  readonly summary: Summary
  readonly spending: readonly Spent[]
  readonly count: number
}

/** Address of the file with the whole history. */
export const HISTORY_FILE_PATH = '/archives/export'

/** Address of the file with the entries of a month. */
export const monthFilePath = (month: string): string => `/months/${month}/export`

/** Reads the history. */
export async function fetchHistory(signal: AbortSignal): Promise<History> {
  const source = record(await getJson('/archives', signal), 'history')
  return {
    archives: list(source['archives'], 'archives', parseArchive),
    months: list(source['months'], 'months', parseMonth),
    summary: parseSummary(source['summary']),
    spending: parseSpending(source['spending']),
    count: whole(source, 'count'),
  }
}

/** Archives files: all of them, or none. */
export async function importArchives(files: readonly File[]): Promise<void> {
  const form = new FormData()
  for (const file of files) {
    form.append(FILES_FIELD, file)
  }
  await sendJson('POST', '/archives', form)
}

/** Deletes an imported file, with its entries. */
export async function deleteArchive(id: string): Promise<void> {
  await sendJson('DELETE', `/archives/${id}`)
}

/** Deletes every closed month and imported file, with their entries. */
export async function clearHistory(): Promise<void> {
  await sendJson('DELETE', '/archives')
}

/** Closes a month: its entries stop changing, and join the history. */
export async function closeMonth(month: string): Promise<void> {
  await sendJson('POST', `/months/${month}/close`)
}

/** Opens a closed month again. */
export async function reopenMonth(month: string): Promise<void> {
  await sendJson('POST', `/months/${month}/reopen`)
}

function parseArchive(value: unknown): Archive {
  const source = record(value, 'archive')
  return {
    id: text(source, 'id'),
    name: text(source, 'name'),
    origin: oneOf(source, 'origin', ORIGINS),
    month: optional(source, 'month', text),
    registeredOn: text(source, 'registered_on'),
    summary: parseSummary(source['summary']),
    count: whole(source, 'count'),
  }
}

function parseMonth(value: unknown): MonthHistory {
  const source = record(value, 'month')
  return {
    month: text(source, 'month'),
    summary: parseSummary(source['summary']),
    spending: parseSpending(source['spending']),
    accumulatedCents: whole(source, 'accumulated_cents'),
  }
}
