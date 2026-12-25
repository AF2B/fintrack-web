import { create } from 'zustand'

import { fetchMonths } from '../lib/api/months'
import { type Remote, useRemote } from './useRemote'

type MonthChoice = {
  /** Nothing until a person chooses: the current month then. */
  readonly chosen: string | undefined
  readonly choose: (month: string) => void
}

/** Month being shown, the same on every page. */
export const useMonthChoice = create<MonthChoice>()((set) => ({
  chosen: undefined,
  choose: (month) => set({ chosen: month }),
}))

/** Month being shown, and the ones that can be. */
export type MonthSelection = {
  readonly month: string
  readonly current: string
  readonly months: readonly string[]
}

/** Loads the months. A chosen one that no longer has entries gives way to the current. */
export function useMonth(): Remote<MonthSelection> {
  const chosen = useMonthChoice((state) => state.chosen)
  const remote = useRemote(['months'], fetchMonths)
  if (remote.status !== 'success') {
    return remote
  }
  const { current, months } = remote.data
  const month = chosen !== undefined && months.includes(chosen) ? chosen : current
  return { status: 'success', data: { month, current, months } }
}
