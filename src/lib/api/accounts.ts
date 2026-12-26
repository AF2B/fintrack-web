import { getJson, sendJson } from './client'
import { flag, type Json, list, optional, record, text, whole } from './decode'

/** Days of a credit card. A shorter month uses its last day. */
export type Card = { readonly closingDay: number; readonly dueDay: number }

/** What a credit card charges at once. */
export type Statement = {
  /** First day whose purchases go to the next statement. */
  readonly closesOn: string
  readonly dueOn: string
  /** How many entries it has. */
  readonly count: number
  readonly amountCents: number
  /** What a closed statement still needs; zero for the others. */
  readonly remainingCents: number
  /** What a payment of the next days already covers; `remainingCents` leaves it out. */
  readonly scheduledCents: number
  /**
   * What is still owed from before the first statement of the list, which has it.
   * The debt that the card was registered with is part of it.
   */
  readonly carriedCents: number
  /** What settles the statement: `remainingCents` and `carriedCents` together. */
  readonly payableCents: number
  readonly closed: boolean
}

/** What a person types about a place where they keep money. */
export type AccountInput = {
  readonly name: string
  /** What it had before the first entry: negative when the person owed the bank. */
  readonly initialCents: number
  /** Present when the account is a credit card. */
  readonly card: Card | undefined
}

/** Account that the ledger keeps. A removed one still names old entries. */
export type Account = AccountInput & {
  readonly id: string
  readonly removed: boolean
  /** What it has today. */
  readonly balanceCents: number
}

/** Money that moves between two accounts of the same person. */
export type TransferInput = {
  readonly from: string
  readonly to: string
  readonly amountCents: number
  readonly date: string
  readonly note: string
}

/** Transfer that the ledger keeps. */
export type Transfer = TransferInput & { readonly id: string }

/** Reads every account, the removed ones included. */
export async function fetchAccounts(signal: AbortSignal): Promise<readonly Account[]> {
  return list(await getJson('/accounts', signal), 'accounts', parseAccount)
}

/** Creates an account, and returns its identifier. */
export async function createAccount(input: AccountInput): Promise<string> {
  return text(record(await sendJson('POST', '/accounts', accountBody(input)), 'account'), 'id')
}

/** Changes the name and the initial amount of an account. */
export async function updateAccount(change: {
  readonly id: string
  readonly input: AccountInput
}): Promise<void> {
  await sendJson('PUT', `/accounts/${change.id}`, accountBody(change.input))
}

/** Takes an account out of use. Its entries keep its name. */
export async function removeAccount(id: string): Promise<void> {
  await sendJson('DELETE', `/accounts/${id}`)
}

/** Reads the statements of a credit card, by day. */
export async function fetchStatements(
  id: string,
  signal: AbortSignal,
): Promise<readonly Statement[]> {
  return list(await getJson(`/accounts/${id}/statements`, signal), 'statements', parseStatement)
}

/** Reads the latest transfers. */
export async function fetchTransfers(signal: AbortSignal): Promise<readonly Transfer[]> {
  return list(await getJson('/transfers', signal), 'transfers', parseTransfer)
}

/** Moves money. Sending it again with the same key moves nothing. */
export async function createTransfer(request: {
  readonly key: string
  readonly input: TransferInput
}): Promise<void> {
  await sendJson('POST', '/transfers', transferBody(request.input), request.key)
}

/** Corrects a transfer. */
export async function updateTransfer(change: {
  readonly id: string
  readonly input: TransferInput
}): Promise<void> {
  await sendJson('PUT', `/transfers/${change.id}`, transferBody(change.input))
}

/** Deletes a transfer: the money goes back. */
export async function deleteTransfer(id: string): Promise<void> {
  await sendJson('DELETE', `/transfers/${id}`)
}

function transferBody({ from, to, amountCents, date, note }: TransferInput) {
  return { from, to, amount_cents: amountCents, date, note }
}

function accountBody(input: AccountInput) {
  const { name, initialCents, card } = input
  return {
    name,
    initial_cents: initialCents,
    ...(card !== undefined && { card: { closing_day: card.closingDay, due_day: card.dueDay } }),
  }
}

function parseAccount(value: unknown): Account {
  const source = record(value, 'account')
  return {
    id: text(source, 'id'),
    name: text(source, 'name'),
    initialCents: whole(source, 'initial_cents'),
    card: optional(source, 'card', parseCard),
    removed: flag(source, 'removed'),
    balanceCents: whole(source, 'balance_cents'),
  }
}

function parseCard(source: Json, name: string): Card {
  const card = record(source[name], name)
  return { closingDay: whole(card, 'closing_day'), dueDay: whole(card, 'due_day') }
}

function parseStatement(value: unknown): Statement {
  const source = record(value, 'statement')
  return {
    closesOn: text(source, 'closes_on'),
    dueOn: text(source, 'due_on'),
    count: whole(source, 'count'),
    amountCents: whole(source, 'amount_cents'),
    remainingCents: whole(source, 'remaining_cents'),
    scheduledCents: optional(source, 'scheduled_cents', whole) ?? 0,
    carriedCents: optional(source, 'carried_cents', whole) ?? 0,
    payableCents: optional(source, 'payable_cents', whole) ?? 0,
    closed: flag(source, 'closed'),
  }
}

function parseTransfer(value: unknown): Transfer {
  const source = record(value, 'transfer')
  return {
    id: text(source, 'id'),
    from: text(source, 'from'),
    to: text(source, 'to'),
    amountCents: whole(source, 'amount_cents'),
    date: text(source, 'date'),
    note: text(source, 'note'),
  }
}
