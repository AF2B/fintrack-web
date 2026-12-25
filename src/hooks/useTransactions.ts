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

/** Filter that lists every entry. */
export const NO_FILTER: Filter = { search: '', category: '', direction: '', from: '', to: '' }

/** Loads a month. */
export function useSheet(month: string): Remote<Sheet> {
  return useRemote(sheetKey(month, NO_FILTER), (signal) => fetchSheet(month, NO_FILTER, signal))
}

/** Loads a month, listing only the entries that match the filter. */
export function useFilteredSheet(month: string, filter: Filter): Remote<Sheet> {
  return useRemote(
    sheetKey(month, filter),
    (signal) => fetchSheet(month, filter, signal),
    'previous',
  )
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

/** Deletes every entry of the months that are still open. */
export const useClearTransactions = () => useChange(clearTransactions)
