import {
  type Budget,
  type BudgetStatus,
  copyBudgets,
  fetchBudgets,
  setBudget,
} from '../lib/api/budgets'
import { useChange } from './useChange'
import { type Remote, useRemote } from './useRemote'

export type { Budget, BudgetStatus }

/** Loads the budget of every category in a month. */
export function useBudgets(month: string): Remote<readonly Budget[]> {
  return useRemote(['budgets', month], (signal) => fetchBudgets(month, signal))
}

/** Chooses the limit of a category in a month. */
export const useSetBudget = () => useChange(setBudget)

/** Repeats the limits of an earlier month. */
export const useCopyBudgets = () => useChange(copyBudgets)
