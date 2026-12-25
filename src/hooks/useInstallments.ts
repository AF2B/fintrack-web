import {
  anticipatePlan,
  createPlan,
  deletePlan,
  fetchPlans,
  type Plan,
  type Plans,
  settlePlan,
} from '../lib/api/installments'
import { useChange } from './useChange'
import { type Remote, useRemote } from './useRemote'

export type { Plan, Plans }

/** Loads the purchases with something still to pay. */
export function usePlans(): Remote<Plans> {
  return useRemote(['installment-plans'], fetchPlans)
}

/** Splits a purchase over months. */
export const useCreatePlan = () => useChange(createPlan)

/** Pays today everything that is left of a plan. */
export const useSettlePlan = () => useChange(settlePlan)

/** Pays today the next installment of a plan. */
export const useAnticipatePlan = () => useChange(anticipatePlan)

/** Deletes a plan, with its installments. */
export const useDeletePlan = () => useChange(deletePlan)
