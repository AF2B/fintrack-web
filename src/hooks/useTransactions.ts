import {
  assignTransactions,
  clearTransactions,
  createTransaction,
  deleteTransactions,
  type Direction,
  DIRECTIONS,
  type Entry,
  fetchSheet,
  fetchStatementEntries,
  type Filter,
  NO_ACCOUNT,
  type Found,
  type Movement,
  moveTransactions,
  restoreTransactions,
  searchTransactions,
  type Sheet,
  type Spent,
  type Summary,
  type TagTotal,
  type Transaction,
  updateTransaction,
} from '../lib/api/transactions'
import { useChange } from './useChange'
import { type Remote, useRemote } from './useRemote'

export { DIRECTIONS }
export type {
  Direction,
  Entry,
  Filter,
  Found,
  Movement,
  Sheet,
  Spent,
  Summary,
  TagTotal,
  Transaction,
}

/** First date that the server accepts. */
const FIRST_DATE = '1900-01-01'

export { NO_ACCOUNT }

/** Filter that lists every entry. */
export const NO_FILTER: Filter = {
  search: '',
  tag: '',
  account: '',
  category: '',
  direction: '',
  from: '',
  to: '',
}

/** Loads a month. */
export function useSheet(month: string): Remote<Sheet> {
  return useRemote(sheetKey(month, NO_FILTER), (signal) => fetchSheet(month, NO_FILTER, signal))
}

/** Loads a month, listing only the entries that match the filter. */
export function useFilteredSheet(month: string, filter: Filter): Remote<Sheet> {
  const ready = { ...filter, from: wholeDate(filter.from), to: wholeDate(filter.to) }
  return useRemote(sheetKey(month, ready), (signal) => fetchSheet(month, ready, signal), 'previous')
}

/** Loads what is in a statement of a credit card, told by the day it closes. */
export function useStatementEntries(card: string, closesOn: string): Remote<Found> {
  return useRemote(['statement', card, closesOn], (signal) =>
    fetchStatementEntries(card, closesOn, signal),
  )
}

/** Looks for entries in every month: the days of the filter only tell about one. */
export function useSearch(filter: Filter): Remote<Found> {
  const everyDay = { ...filter, from: '', to: '' }
  return useRemote(['search', ...Object.values(everyDay)], (signal) =>
    searchTransactions(everyDay, signal),
  )
}

/**
 * While a person types 2026, the browser reports the years 2, 20 and 202. A digit too
 * many makes 20266, which the server refuses.
 */
function wholeDate(date: string): string {
  return date.length !== FIRST_DATE.length || date < FIRST_DATE ? '' : date
}

function sheetKey(month: string, filter: Filter): readonly string[] {
  return ['sheet', month, ...Object.values(filter)]
}

/** Creates an entry. */
export const useCreateTransaction = () => useChange(createTransaction)

/** Replaces an entry. */
export const useUpdateTransaction = () => useChange(updateTransaction)

/** Moves entries to a category. */
export const useMoveTransactions = () => useChange(moveTransactions)

/** Moves entries to an account, or out of any. */
export const useAssignTransactions = () => useChange(assignTransactions)

/** Deletes entries. */
export const useDeleteTransactions = () => useChange(deleteTransactions)

/** Takes back entries that were deleted a moment ago. */
export const useRestoreTransactions = () => useChange(restoreTransactions)

/** Deletes every entry of the months that are still open. */
export const useClearTransactions = () => useChange(clearTransactions)
