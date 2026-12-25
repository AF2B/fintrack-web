import {
  type Category,
  type CategoryInput,
  createCategory,
  fetchCategories,
  removeCategory,
} from '../lib/api/categories'
import { useChange } from './useChange'
import { type Remote, useRemote } from './useRemote'

export type { Category, CategoryInput }

/** Loads every category, the removed ones included. */
export function useCategories(): Remote<readonly Category[]> {
  return useRemote(['categories'], fetchCategories)
}

/** Creates a category. */
export const useCreateCategory = () => useChange(createCategory)

/** Takes a category out of the new entries. */
export const useRemoveCategory = () => useChange(removeCategory)
