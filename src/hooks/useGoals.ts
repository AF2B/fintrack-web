import {
  contribute,
  createGoal,
  deleteGoal,
  fetchGoals,
  type Goal,
  GOAL_KINDS,
  type GoalInput,
  type GoalKind,
  type Goals,
  type GoalsSummary,
  type GoalStatus,
  updateGoal,
} from '../lib/api/goals'
import { useChange } from './useChange'
import { type Remote, useRemote } from './useRemote'

export { GOAL_KINDS }
export type { Goal, GoalInput, GoalKind, Goals, GoalsSummary, GoalStatus }

/** Loads the goals. */
export function useGoals(): Remote<Goals> {
  return useRemote(['goals'], fetchGoals)
}

/** Creates a goal. */
export const useCreateGoal = () => useChange(createGoal)

/** Changes a goal. */
export const useUpdateGoal = () => useChange(updateGoal)

/** Deletes a goal, with its contributions. */
export const useDeleteGoal = () => useChange(deleteGoal)

/** Puts money in a goal. */
export const useContribute = () => useChange(contribute)
