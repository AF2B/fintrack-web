import { useState } from 'react'

import { GOAL_TEXTS } from '../../constants/goals'
import { type Goal, type Goals, type GoalsSummary, useGoals } from '../../hooks/useGoals'
import { formatCents } from '../../lib/format'
import { Button } from '../shared/Button'
import { Figures } from '../shared/Figures'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'
import { ContributionDialog } from './ContributionDialog'
import { ContributionsDialog } from './ContributionsDialog'
import { GoalCard } from './GoalCard'
import { GoalDialog } from './GoalDialog'
import styles from './GoalsPanel.module.css'

/** Window that is open over the goals. */
type OpenDialog =
  | { readonly kind: 'create' }
  | { readonly kind: 'edit'; readonly goal: Goal }
  | { readonly kind: 'contribute'; readonly goal: Goal }
  | { readonly kind: 'history'; readonly goal: Goal }

/** Every goal, and what they add up to. */
export function GoalsPanel() {
  const goals = useGoals()
  const [dialog, setDialog] = useState<OpenDialog>()
  return (
    <Panel
      title={GOAL_TEXTS.goals}
      actions={<Button onClick={() => setDialog({ kind: 'create' })}>{GOAL_TEXTS.add}</Button>}
    >
      <Loaded remote={goals}>{(data) => <GoalList goals={data} onOpen={setDialog} />}</Loaded>
      {dialog !== undefined && <GoalWindow dialog={dialog} onClose={() => setDialog(undefined)} />}
    </Panel>
  )
}

function GoalList({
  goals: { goals, summary },
  onOpen,
}: {
  readonly goals: Goals
  readonly onOpen: (dialog: OpenDialog) => void
}) {
  if (goals.length === 0) {
    return <p className={table.empty}>{GOAL_TEXTS.empty}</p>
  }
  return (
    <div className={styles.goals}>
      <Totals summary={summary} />
      <ul className={styles.cards}>
        {goals.map((goal) => (
          <li key={goal.id}>
            <GoalCard
              goal={goal}
              onEdit={() => onOpen({ kind: 'edit', goal })}
              onContribute={() => onOpen({ kind: 'contribute', goal })}
              onHistory={() => onOpen({ kind: 'history', goal })}
            />
          </li>
        ))}
      </ul>
    </div>
  )
}

function Totals({ summary }: { readonly summary: GoalsSummary }) {
  return (
    <Figures
      label={GOAL_TEXTS.totals}
      figures={[
        { label: GOAL_TEXTS.saved, value: formatCents(summary.savedCents) },
        { label: GOAL_TEXTS.target, value: formatCents(summary.targetCents) },
        { label: GOAL_TEXTS.remaining, value: formatCents(summary.remainingCents) },
        { label: GOAL_TEXTS.monthly, value: formatCents(summary.monthlyCents) },
        {
          label: GOAL_TEXTS.completed,
          value: GOAL_TEXTS.completedOf(summary.completed, summary.count),
        },
        { label: GOAL_TEXTS.atRisk, value: String(summary.atRisk) },
      ]}
    />
  )
}

function GoalWindow({
  dialog,
  onClose,
}: {
  readonly dialog: OpenDialog
  readonly onClose: () => void
}) {
  switch (dialog.kind) {
    case 'create':
      return <GoalDialog onClose={onClose} />
    case 'edit':
      return <GoalDialog goal={dialog.goal} onClose={onClose} />
    case 'contribute':
      return <ContributionDialog goal={dialog.goal} onClose={onClose} />
    case 'history':
      return <ContributionsDialog goal={dialog.goal} onClose={onClose} />
    default:
      return dialog satisfies never
  }
}
