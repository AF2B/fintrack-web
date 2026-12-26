import { sendJson } from './client'
import { flag, type Json, list, optional, record, text } from './decode'
import { filesForm } from './files'
import { type Entry, entryBody, parseMovement } from './transactions'

/** Entry of a file, still not recorded. */
export type ReviewedEntry = Entry & {
  /** Description of an entry that the person already has, with the same day and amount. */
  readonly repeats: string | undefined
  /** The month is closed: the entry cannot be recorded. */
  readonly closed: boolean
  /** Account that the file names and the person does not have. */
  readonly unknownAccount: UnknownAccount | undefined
}

/** Account that only a file knows. */
export type UnknownAccount = {
  readonly name: string
  /** Note of the entry once the account exists: it no longer has to keep the name. */
  readonly note: string
}

/** Reads files and records nothing. */
export async function reviewFiles(files: readonly File[]): Promise<readonly ReviewedEntry[]> {
  const answer = record(
    await sendJson('POST', '/transactions/review', filesForm(files)),
    'reviewed files',
  )
  return list(answer['entries'], 'entries', parseReviewed)
}

/** Records every entry, or none. Sending it again with the same key records nothing. */
export async function createBatch(request: {
  readonly key: string
  readonly entries: readonly Entry[]
}): Promise<void> {
  const body = { entries: request.entries.map(entryBody) }
  await sendJson('POST', '/transactions/batch', body, request.key)
}

function parseReviewed(value: unknown): ReviewedEntry {
  const source = record(value, 'reviewed entry')
  return {
    ...parseMovement(source),
    date: text(source, 'date'),
    repeats: optional(source, 'repeats', text),
    closed: flag(source, 'closed'),
    unknownAccount: optional(source, 'unknown_account', parseUnknown),
  }
}

function parseUnknown(source: Json, name: string): UnknownAccount {
  const account = record(source[name], name)
  return { name: text(account, 'name'), note: text(account, 'note') }
}
