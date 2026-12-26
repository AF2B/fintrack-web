import { getJson, sendJson } from './client'
import { flag, type Json, list, oneOf, optional, record, text, whole } from './decode'

/** Ways that money moves, with the codes of the services. */
export const DIRECTIONS = ['saida', 'entrada'] as const

/** Income or expense. */
export type Direction = (typeof DIRECTIONS)[number]

/** What a person types about money that moves, no matter when. */
export type Movement = {
  readonly description: string
  readonly category: string
  readonly direction: Direction
  readonly amountCents: number
  readonly note: string
  /** Where the money came from or went to. An empty text is no account. */
  readonly account: string
}

/** Movement that happens on a day. */
export type Entry = Movement & { readonly date: string }

/** Place of an entry in a purchase split over months. */
export type Installment = {
  readonly planId: string
  readonly number: number
  readonly count: number
}

/** Entry that the ledger keeps. */
export type Transaction = Entry & {
  readonly id: string
  readonly installment: Installment | undefined
  /** A file proves the entry. */
  readonly hasReceipt: boolean
  /** The items of the purchase are known. */
  readonly hasCoupon: boolean
}

/** Totals of a period. */
export type Summary = {
  readonly incomeCents: number
  readonly expenseCents: number
  readonly balanceCents: number
  /** How much of the income was spent. */
  readonly spendingRateBp: number
}

/** What went to a category. */
export type Spent = {
  readonly category: string
  readonly totalCents: number
  readonly shareBp: number
}

/** What the entries with a tag add up to. A tag is a #word in the note. */
export type TagTotal = {
  readonly tag: string
  readonly count: number
  readonly incomeCents: number
  readonly expenseCents: number
}

/** Balance at the end of a day. */
export type BalancePoint = { readonly date: string; readonly balanceCents: number }

/** Month of the ledger. The totals ignore the filter: only the list follows it. */
export type Sheet = {
  readonly month: string
  /** A closed month cannot change. */
  readonly closed: boolean
  readonly transactions: readonly Transaction[]
  /** Every entry of the month, listed or not. */
  readonly count: number
  readonly summary: Summary
  readonly spending: readonly Spent[]
  readonly tags: readonly TagTotal[]
  readonly balance: readonly BalancePoint[]
}

/** What a search finds in every month. */
export type Found = {
  /** The newest entries, up to a limit. */
  readonly transactions: readonly Transaction[]
  /** Everything that was found, listed or not. */
  readonly count: number
  readonly summary: Summary
}

/** Account of a filter that lists what is in none. */
export const NO_ACCOUNT = 'none'

/** Which entries of a month to list. An empty text lists all. */
export type Filter = {
  readonly search: string
  readonly tag: string
  /** Identifier of an account, or {@link NO_ACCOUNT}. */
  readonly account: string
  readonly category: string
  readonly direction: Direction | ''
  readonly from: string
  readonly to: string
}

/** Reads a month. */
export async function fetchSheet(
  month: string,
  filter: Filter,
  signal: AbortSignal,
): Promise<Sheet> {
  const query = new URLSearchParams([['month', month], ...chosenIn(filter)])
  const answer = record(await getJson(`/transactions?${query.toString()}`, signal), 'sheet')
  return {
    month: text(answer, 'month'),
    closed: flag(answer, 'closed'),
    transactions: list(answer['transactions'], 'transactions', parseTransaction),
    count: whole(answer, 'count'),
    summary: parseSummary(answer['summary']),
    spending: parseSpending(answer['spending']),
    tags: list(answer['tags'], 'tags', parseTag),
    balance: list(answer['balance'], 'balance', parseBalance),
  }
}

/** Looks for entries in every month. */
export async function searchTransactions(filter: Filter, signal: AbortSignal): Promise<Found> {
  const query = new URLSearchParams(chosenIn(filter))
  return parseFound(await getJson(`/transactions/search?${query.toString()}`, signal))
}

/** Reads what is in a statement of a credit card, told by the day it closes. */
export async function fetchStatementEntries(
  card: string,
  closesOn: string,
  signal: AbortSignal,
): Promise<Found> {
  return parseFound(await getJson(`/accounts/${card}/statements/${closesOn}`, signal))
}

/**
 * Creates an entry. Sending it again with the same key creates nothing.
 *
 * @returns the identifier of the entry
 */
export async function createTransaction(request: {
  readonly key: string
  readonly entry: Entry
}): Promise<string> {
  const { key, entry } = request
  return text(record(await sendJson('POST', '/transactions', entryBody(entry), key), 'entry'), 'id')
}

/** Replaces an entry. */
export async function updateTransaction(change: {
  readonly id: string
  readonly entry: Entry
}): Promise<void> {
  await sendJson('PUT', `/transactions/${change.id}`, entryBody(change.entry))
}

/** Moves entries to a category: all of them, or none. */
export async function moveTransactions(change: {
  readonly ids: readonly string[]
  readonly category: string
}): Promise<void> {
  await sendJson('POST', '/transactions/category', change)
}

/** Moves entries to an account, or out of any: all of them, or none. */
export async function assignTransactions(change: {
  readonly ids: readonly string[]
  /** An empty text is no account. */
  readonly account: string
}): Promise<void> {
  const { ids, account } = change
  await sendJson('POST', '/transactions/account', { ids, ...(account !== '' && { account }) })
}

/** Deletes entries: all of them, or none. */
export async function deleteTransactions(ids: readonly string[]): Promise<void> {
  await sendJson('POST', '/transactions/delete', { ids })
}

/** Takes back entries that were deleted a moment ago: all of them, or none. */
export async function restoreTransactions(ids: readonly string[]): Promise<void> {
  await sendJson('POST', '/transactions/restore', { ids })
}

/** Deletes every entry of the months that are still open. */
export async function clearTransactions(): Promise<void> {
  await sendJson('DELETE', '/transactions')
}

/** Writes an entry as the services read it. */
export function entryBody(entry: Entry): Json {
  return { ...movementBody(entry), date: entry.date }
}

/** Writes a movement as the services read it. */
export function movementBody(movement: Movement): Json {
  return {
    description: movement.description,
    category: movement.category,
    direction: movement.direction,
    amount_cents: movement.amountCents,
    note: movement.note,
    ...(movement.account !== '' && { account: movement.account }),
  }
}

/** Validates the totals of a period. */
export function parseSummary(value: unknown): Summary {
  const source = record(value, 'summary')
  return {
    incomeCents: whole(source, 'income_cents'),
    expenseCents: whole(source, 'expense_cents'),
    balanceCents: whole(source, 'balance_cents'),
    spendingRateBp: whole(source, 'spending_rate_bp'),
  }
}

/** Validates what went to each category. */
export function parseSpending(value: unknown): readonly Spent[] {
  return list(value, 'spending', (item) => {
    const source = record(item, 'spent')
    return {
      category: text(source, 'category'),
      totalCents: whole(source, 'total_cents'),
      shareBp: whole(source, 'share_bp'),
    }
  })
}

/** Validates what a person typed about money that moves. */
export function parseMovement(source: Json): Movement {
  return {
    description: text(source, 'description'),
    category: text(source, 'category'),
    direction: oneOf(source, 'direction', DIRECTIONS),
    amountCents: whole(source, 'amount_cents'),
    note: text(source, 'note'),
    account: optional(source, 'account', text) ?? '',
  }
}

/** An empty text accepts everything, and is not sent. */
function chosenIn(filter: Filter): [string, string][] {
  return Object.entries(filter).filter(([, value]) => value !== '')
}

function parseFound(value: unknown): Found {
  const source = record(value, 'found entries')
  return {
    transactions: list(source['transactions'], 'transactions', parseTransaction),
    count: whole(source, 'count'),
    summary: parseSummary(source['summary']),
  }
}

/** Validates an entry that the ledger keeps. */
export function parseTransaction(value: unknown): Transaction {
  const source = record(value, 'transaction')
  return {
    ...parseMovement(source),
    id: text(source, 'id'),
    date: text(source, 'date'),
    installment: optional(source, 'installment', parseInstallment),
    hasReceipt: optional(source, 'has_receipt', flag) ?? false,
    hasCoupon: optional(source, 'has_coupon', flag) ?? false,
  }
}

function parseInstallment(source: Json, name: string): Installment {
  const installment = record(source[name], name)
  return {
    planId: text(installment, 'plan_id'),
    number: whole(installment, 'number'),
    count: whole(installment, 'count'),
  }
}

function parseBalance(value: unknown): BalancePoint {
  const source = record(value, 'balance')
  return { date: text(source, 'date'), balanceCents: whole(source, 'balance_cents') }
}

function parseTag(value: unknown): TagTotal {
  const source = record(value, 'tag')
  return {
    tag: text(source, 'tag'),
    count: whole(source, 'count'),
    incomeCents: whole(source, 'income_cents'),
    expenseCents: whole(source, 'expense_cents'),
  }
}
