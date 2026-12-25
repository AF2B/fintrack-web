import { type Category, fetchCategories } from '../lib/api/categories'
import { type Remote, useRemote } from './useRemote'

export type { Category }

/** Loads every category, the removed ones included. */
export function useCategories(): Remote<readonly Category[]> {
  return useRemote(['categories'], fetchCategories)
}
