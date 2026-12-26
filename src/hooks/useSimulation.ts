import { create } from 'zustand'

import { addMonths, monthOf, today } from '../lib/format'
import {
  type CardOutlook,
  type Change,
  changeFields,
  type ChangeKind,
  type Outlook,
  simulate,
  type Simulation,
} from '../lib/api/simulation'
import { type Remote, useRemote } from './useRemote'

export type { CardOutlook, Change, ChangeKind, Outlook, Simulation }

/** Change with the name that a person knows it by. */
export type NamedChange = { readonly id: string; readonly label: string; readonly change: Change }

/** Why a change does nothing: the ledger refuses it, or it starts after the period. */
export type ChangeProblem = 'refused' | 'late'

/** Change of the list, and what is wrong with it. */
export type ListedChange = NamedChange & { readonly problem: ChangeProblem | undefined }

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
  const scenario = { months, livingCents, changes: changes.map(({ change }) => fromToday(change)) }
  return useRemote(['simulation', JSON.stringify(scenario)], () => simulate(scenario), 'previous')
}

/** Lists the changes, with the ones that do nothing marked. */
export function useListedChanges(): readonly ListedChange[] {
  const { months, changes } = useScenario()
  const refused = refusedFields(useSimulation())
  const fields = changeFields(changes.map(({ change }) => change))
  const lastMonth = addMonths(monthOf(today()), months - 1)
  return changes.map(({ id, label, change }, index) => ({
    id,
    label,
    change: fromToday(change),
    problem: refused.includes(fields[index] ?? '') ? 'refused' : lateness(change, lastMonth),
  }))
}

function lateness(change: Change, lastMonth: string): ChangeProblem | undefined {
  return startOf(change) > lastMonth ? 'late' : undefined
}

function refusedFields(simulation: Remote<Simulation>): readonly string[] {
  return simulation.status === 'error' ? simulation.failure.fields : []
}

/** Nothing is bought in the past: the page may stay open for days. */
function fromToday(change: Change): Change {
  return change.kind === 'purchase' && change.date < today() ? { ...change, date: today() } : change
}

/** First month that a change touches. */
function startOf(change: Change): string {
  switch (change.kind) {
    case 'purchase':
      return monthOf(change.date)
    case 'monthly':
    case 'recurring':
      return change.from
    case 'settlement':
      return monthOf(today())
    default:
      return change satisfies never
  }
}

/** A plan is paid only once: the last amount counts. */
function isSameSettlement(known: Change, added: Change): boolean {
  return known.kind === 'settlement' && added.kind === 'settlement' && known.planId === added.planId
}
