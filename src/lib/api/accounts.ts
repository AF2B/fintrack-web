import { getJson, sendJson } from './client'
import { flag, list, record, text, whole } from './decode'

/** What a person types about a place where they keep money. */
export type AccountInput = {
  readonly name: string
  /** What it had before the first entry: negative when the person owed the bank. */
  readonly initialCents: number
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

/** Creates an account. */
export async function createAccount(input: AccountInput): Promise<void> {
  await sendJson('POST', '/accounts', accountBody(input))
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

/** Reads the latest transfers. */
export async function fetchTransfers(signal: AbortSignal): Promise<readonly Transfer[]> {
  return list(await getJson('/transfers', signal), 'transfers', parseTransfer)
}

/** Moves money. Sending it again with the same key moves nothing. */
export async function createTransfer(request: {
  readonly key: string
  readonly input: TransferInput
}): Promise<void> {
  const { from, to, amountCents, date, note } = request.input
  const body = { from, to, amount_cents: amountCents, date, note }
  await sendJson('POST', '/transfers', body, request.key)
}

/** Deletes a transfer: the money goes back. */
export async function deleteTransfer(id: string): Promise<void> {
  await sendJson('DELETE', `/transfers/${id}`)
}

function accountBody(input: AccountInput) {
  return { name: input.name, initial_cents: input.initialCents }
}

function parseAccount(value: unknown): Account {
  const source = record(value, 'account')
  return {
    id: text(source, 'id'),
    name: text(source, 'name'),
    initialCents: whole(source, 'initial_cents'),
    removed: flag(source, 'removed'),
    balanceCents: whole(source, 'balance_cents'),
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
