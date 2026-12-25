import { DIRECTIONS, type Movement } from '../../hooks/useTransactions'
import { monthOf } from '../../lib/format'
import { readCents } from './AmountField'
import { readText } from './Form'

/** Movement that was typed, or the fields that must change first. */
export type TypedMovement = {
  readonly movement: Movement | undefined
  readonly invalid: readonly string[]
}

/** Reads what {@link EntryFields} asks. The ledger checks everything else. */
export function readMovement(data: FormData): TypedMovement {
  const amountCents = readCents(data, 'amount_cents')
  const direction = DIRECTIONS.find((code) => code === readText(data, 'direction'))
  if (amountCents === undefined || amountCents === 0) {
    return { movement: undefined, invalid: ['amount_cents'] }
  }
  if (direction === undefined) {
    return { movement: undefined, invalid: ['direction'] }
  }
  return {
    movement: {
      description: readText(data, 'description'),
      category: readText(data, 'category'),
      direction,
      amountCents,
      note: readText(data, 'note'),
    },
    invalid: [],
  }
}

/** Today when the month is the current one, or its first day. */
export function firstDateOf(month: string, now: Date = new Date()): string {
  const today = [
    now.getFullYear(),
    String(now.getMonth() + 1).padStart(2, '0'),
    String(now.getDate()).padStart(2, '0'),
  ].join('-')
  return monthOf(today) === month ? today : `${month}-01`
}
