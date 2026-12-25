import {
  clearTransactions,
  createTransaction,
  deleteTransaction,
  type Direction,
  DIRECTIONS,
  type Entry,
  fetchSheet,
  type Filter,
  type Movement,
  restoreTransaction,
  type Sheet,
  type Spent,
  type Summary,
  type Transaction,
  updateTransaction,
} from '../lib/api/transactions'
import { useChange } from './useChange'
import { type Remote, useRemote } from './useRemote'

export { DIRECTIONS }
export type { Direction, Entry, Filter, Movement, Sheet, Spent, Summary, Transaction }

/** First date that the server accepts. */
const FIRST_DATE = '1900-01-01'

/** Filter that lists every entry. */
export const NO_FILTER: Filter = { search: '', category: '', direction: '', from: '', to: '' }

/** Loads a month. */
export function useSheet(month: string): Remote<Sheet> {
  return useRemote(sheetKey(month, NO_FILTER), (signal) => fetchSheet(month, NO_FILTER, signal))
}

/** Loads a month, listing only the entries that match the filter. */
export function useFilteredSheet(month: string, filter: Filter): Remote<Sheet> {
  const ready = { ...filter, from: wholeDate(filter.from), to: wholeDate(filter.to) }
  return useRemote(sheetKey(month, ready), (signal) => fetchSheet(month, ready, signal), 'previous')
}

/** While a person types 2026, the browser reports the years 2, 20 and 202. */
function wholeDate(date: string): string {
  return date < FIRST_DATE ? '' : date
}

function sheetKey(month: string, filter: Filter): readonly string[] {
  return ['sheet', month, ...Object.values(filter)]
}

/** Creates an entry. */
export const useCreateTransaction = () => useChange(createTransaction)

/** Replaces an entry. */
export const useUpdateTransaction = () => useChange(updateTransaction)

/** Deletes an entry. */
export const useDeleteTransaction = () => useChange(deleteTransaction)

/** Takes back an entry that was deleted a moment ago. */
export const useRestoreTransaction = () => useChange(restoreTransaction)

/** Deletes every entry of the months that are still open. */
export const useClearTransactions = () => useChange(clearTransactions)
