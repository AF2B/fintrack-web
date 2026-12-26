import {
  type Budget,
  type Budgets,
  type BudgetsSummary,
  type BudgetStatus,
  copyBudgets,
  fetchBudgets,
  fetchUsual,
  setBudget,
  type Usual,
} from '../lib/api/budgets'
import { useChange } from './useChange'
import { type Remote, useRemote } from './useRemote'

export type { Budget, Budgets, BudgetsSummary, BudgetStatus }

/** Loads the budget of every category in a month, and their totals. */
export function useBudgets(month: string): Remote<Budgets> {
  return useRemote(['budgets', month], (signal) => fetchBudgets(month, signal))
}

/** Loads what was usually spent before a month. */
export function useUsual(month: string): Remote<Usual> {
  return useRemote(['usual', month], (signal) => fetchUsual(month, signal))
}

/** Chooses the limit of a category in a month. */
export const useSetBudget = () => useChange(setBudget)

/** Repeats the limits of an earlier month. */
export const useCopyBudgets = () => useChange(copyBudgets)
