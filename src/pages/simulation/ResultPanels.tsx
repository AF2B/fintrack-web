import { useState } from 'react'

import { SIMULATION_TEXTS } from '../../constants/simulation'
import { useGoals } from '../../hooks/useGoals'
import {
  type CardOutlook,
  type Outlook,
  type Simulation,
  useScenario,
  useSimulation,
} from '../../hooks/useSimulation'
import { formatCents, formatDate, formatMonth, formatShortMonth } from '../../lib/format'
import { Button } from '../shared/Button'
import { LineChart } from '../shared/LineChart'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'
import { LivingDialog } from './LivingDialog'
import styles from './ResultPanels.module.css'

/** What to compare between two outlooks, in order. */
const MEASURES: readonly {
  readonly label: string
  readonly read: (outlook: Outlook) => string
}[] = [
  { label: SIMULATION_TEXTS.average, read: ({ averageCents }) => formatCents(averageCents) },
  { label: SIMULATION_TEXTS.lowest, read: ({ lowestCents }) => formatCents(lowestCents) },
  {
    label: SIMULATION_TEXTS.final,
    read: ({ months }) => formatCents(months.at(-1)?.accumulatedCents ?? 0),
  },
  {
    label: SIMULATION_TEXTS.negative,
    read: ({ negativeMonth }) =>
      negativeMonth === undefined ? SIMULATION_TEXTS.never : formatMonth(negativeMonth),
  },
]

/** The months as they are, and how they would be. */
export function ResultPanels() {
  const simulation = useSimulation()
  const isChanged = useScenario(({ changes }) => changes.length > 0)
  return (
    <Loaded remote={simulation}>
      {(result) => (
        <>
          <Panel title={SIMULATION_TEXTS.result}>
            <Comparison simulation={result} isChanged={isChanged} />
            <GoalsNote averageCents={result.changed.averageCents} />
            <LivingNote livingCents={result.livingCents} />
            <BalanceChart simulation={result} isChanged={isChanged} />
          </Panel>
          {result.cards.length > 0 && <CardsPanel cards={result.cards} />}
        </>
      )}
    </Loaded>
  )
}

type ComparisonProps = { readonly simulation: Simulation; readonly isChanged: boolean }

function Comparison({ simulation, isChanged }: ComparisonProps) {
  return (
    <div className={table.frame}>
      <table className={`${table.table} ${table.stacked}`}>
        <thead>
          <tr>
            <th scope="col">{SIMULATION_TEXTS.measure}</th>
            <th scope="col" className={table.number}>
              {SIMULATION_TEXTS.current}
            </th>
            {isChanged && (
              <th scope="col" className={table.number}>
                {SIMULATION_TEXTS.changed}
              </th>
            )}
          </tr>
        </thead>
        <tbody>
          {MEASURES.map(({ label, read }) => (
            <tr key={label}>
              <th scope="row">{label}</th>
              <td data-label={SIMULATION_TEXTS.current} className={table.number}>
                {read(simulation.current)}
              </td>
              {isChanged && (
                <td data-label={SIMULATION_TEXTS.changed} className={table.number}>
                  {read(simulation.changed)}
                </td>
              )}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}

/** Tells whether what is left pays for the goals. Who has none sees nothing. */
function GoalsNote({ averageCents }: { readonly averageCents: number }) {
  const goals = useGoals()
  if (goals.status !== 'success' || goals.data.summary.monthlyCents === 0) {
    return undefined
  }
  const { monthlyCents } = goals.data.summary
  return (
    <p className={styles.note}>
      {SIMULATION_TEXTS.goals(formatCents(monthlyCents))}{' '}
      <strong>
        {averageCents >= monthlyCents ? SIMULATION_TEXTS.goalsCovered : SIMULATION_TEXTS.goalsLate}
      </strong>
    </p>
  )
}

function LivingNote({ livingCents }: { readonly livingCents: number }) {
  const [isChanging, setIsChanging] = useState(false)
  return (
    <div className={styles.note}>
      {SIMULATION_TEXTS.living(formatCents(livingCents))}{' '}
      <Button kind="quiet" onClick={() => setIsChanging(true)}>
        {SIMULATION_TEXTS.changeLiving}
      </Button>
      {isChanging && (
        <LivingDialog livingCents={livingCents} onClose={() => setIsChanging(false)} />
      )}
    </div>
  )
}

function BalanceChart({ simulation: { current, changed }, isChanged }: ComparisonProps) {
  return (
    <LineChart
      label={isChanged ? SIMULATION_TEXTS.changed : SIMULATION_TEXTS.balance}
      moment={SIMULATION_TEXTS.months}
      format={formatCents}
      points={changed.months.map(({ month, accumulatedCents }, position) => ({
        position,
        value: accumulatedCents,
        label: formatShortMonth(month),
      }))}
      {...(isChanged && {
        before: {
          label: SIMULATION_TEXTS.current,
          values: current.months.map(({ accumulatedCents }) => accumulatedCents),
        },
      })}
    />
  )
}

function CardsPanel({ cards }: { readonly cards: readonly CardOutlook[] }) {
  return (
    <Panel title={SIMULATION_TEXTS.cards}>
      <div className={table.frame}>
        <table className={`${table.table} ${table.stacked}`}>
          <thead>
            <tr>
              <th scope="col">{SIMULATION_TEXTS.card}</th>
              <th scope="col">{SIMULATION_TEXTS.dueOn}</th>
              <th scope="col" className={table.number}>
                {SIMULATION_TEXTS.current}
              </th>
              <th scope="col" className={table.number}>
                {SIMULATION_TEXTS.changed}
              </th>
            </tr>
          </thead>
          <tbody>
            {cards.map(({ account, name, dueOn, currentCents, changedCents }) => (
              <tr key={`${account} ${dueOn}`}>
                <th scope="row">{name}</th>
                <td data-label={SIMULATION_TEXTS.dueOn}>{formatDate(dueOn)}</td>
                <td data-label={SIMULATION_TEXTS.current} className={table.number}>
                  {formatCents(currentCents)}
                </td>
                <td data-label={SIMULATION_TEXTS.changed} className={table.number}>
                  {formatCents(changedCents)}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </Panel>
  )
}
