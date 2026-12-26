import {
  contribute,
  createGoal,
  deleteContribution,
  deleteGoal,
  fetchContributions,
  fetchGoals,
  type Goal,
  GOAL_KINDS,
  type GoalInput,
  type GoalKind,
  type Goals,
  type GoalsSummary,
  type GoalStatus,
  GOALS_FILE_PATH,
  importGoals,
  type MadeContribution,
  updateGoal,
} from '../lib/api/goals'
import { useChange } from './useChange'
import { type Remote, useRemote } from './useRemote'

export { GOAL_KINDS, GOALS_FILE_PATH }
export type { Goal, GoalInput, GoalKind, Goals, GoalsSummary, GoalStatus, MadeContribution }

/** Loads the goals. */
export function useGoals(): Remote<Goals> {
  return useRemote(['goals'], fetchGoals)
}

/** Loads the contributions of a goal, the latest first. */
export function useContributions(goalId: string): Remote<readonly MadeContribution[]> {
  return useRemote(['contributions', goalId], (signal) => fetchContributions(goalId, signal))
}

/** Creates a goal. */
export const useCreateGoal = () => useChange(createGoal)

/** Changes a goal. */
export const useUpdateGoal = () => useChange(updateGoal)

/** Deletes a goal, with its contributions. */
export const useDeleteGoal = () => useChange(deleteGoal)

/** Puts money in a goal. */
export const useContribute = () => useChange(contribute)

/** Takes a contribution back. */
export const useDeleteContribution = () => useChange(deleteContribution)

/** Reads goals and budgets from a file. */
export const useImportGoals = () => useChange(importGoals)
