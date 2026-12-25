import {
  applyRecurring,
  createRecurring,
  deleteRecurring,
  fetchRecurring,
  type Recurring,
  updateRecurring,
} from '../lib/api/recurring'
import { useChange } from './useChange'
import { type Remote, useRemote } from './useRemote'

export type { Recurring }

/** Loads the recurring entries. */
export function useRecurring(): Remote<readonly Recurring[]> {
  return useRemote(['recurring'], fetchRecurring)
}

/** Creates a recurring entry. */
export const useCreateRecurring = () => useChange(createRecurring)

/** Changes a recurring entry. */
export const useUpdateRecurring = () => useChange(updateRecurring)

/** Deletes a recurring entry. */
export const useDeleteRecurring = () => useChange(deleteRecurring)

/** Creates the entries of a month. */
export const useApplyRecurring = () => useChange(applyRecurring)
