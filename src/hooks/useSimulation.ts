import { create } from 'zustand'

import {
  type CardOutlook,
  type Change,
  type ChangeKind,
  type Outlook,
  simulate,
  type Simulation,
} from '../lib/api/simulation'
import { type Remote, useRemote } from './useRemote'

export type { CardOutlook, Change, ChangeKind, Outlook, Simulation }

/** Change with the name that a person knows it by. */
export type NamedChange = { readonly id: string; readonly label: string; readonly change: Change }

type ScenarioState = {
  readonly months: number
  readonly livingCents: number | undefined
  readonly changes: readonly NamedChange[]
  readonly setMonths: (months: number) => void
  /** Takes the usual daily spending when it is `undefined`. */
  readonly setLiving: (livingCents: number | undefined) => void
  readonly add: (label: string, change: Change) => void
  readonly remove: (id: string) => void
  readonly clear: () => void
}

const DEFAULT_MONTHS = 12

/** Scenario being simulated. It lasts until the page is closed. */
export const useScenario = create<ScenarioState>()((set) => ({
  months: DEFAULT_MONTHS,
  livingCents: undefined,
  changes: [],
  setMonths: (months) => set({ months }),
  setLiving: (livingCents) => set({ livingCents }),
  add: (label, change) =>
    set(({ changes }) => ({
      changes: [
        ...changes.filter((known) => !isSameSettlement(known.change, change)),
        { id: crypto.randomUUID(), label, change },
      ],
    })),
  remove: (id) => set(({ changes }) => ({ changes: changes.filter((known) => known.id !== id) })),
  clear: () => set({ changes: [] }),
}))

/** Compares the next months with the scenario of the moment. */
export function useSimulation(): Remote<Simulation> {
  const { months, livingCents, changes } = useScenario()
  const scenario = { months, livingCents, changes: changes.map(({ change }) => change) }
  return useRemote(['simulation', JSON.stringify(scenario)], () => simulate(scenario), 'previous')
}

/** A plan is paid only once: the last amount counts. */
function isSameSettlement(known: Change, added: Change): boolean {
  return known.kind === 'settlement' && added.kind === 'settlement' && known.planId === added.planId
}
