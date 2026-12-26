import {
  applyRecurring,
  createRecurring,
  deleteRecurring,
  fetchRecurring,
  fetchRecurringSummary,
  type Recurring,
  updateRecurring,
} from '../lib/api/recurring'
import type { Summary } from '../lib/api/transactions'
import { useChange } from './useChange'
import { type Remote, useRemote } from './useRemote'

export type { Recurring }

/** Loads the recurring entries. */
export function useRecurring(): Remote<readonly Recurring[]> {
  return useRemote(['recurring'], fetchRecurring)
}

/** Loads what the recurring entries add up to in a month. */
export function useRecurringSummary(): Remote<Summary> {
  return useRemote(['recurring', 'summary'], fetchRecurringSummary)
}

/** Creates a recurring entry. */
export const useCreateRecurring = () => useChange(createRecurring)

/** Changes a recurring entry. */
export const useUpdateRecurring = () => useChange(updateRecurring)

/** Deletes a recurring entry. */
export const useDeleteRecurring = () => useChange(deleteRecurring)

/** Creates the entries of a month. */
export const useApplyRecurring = () => useChange(applyRecurring)
