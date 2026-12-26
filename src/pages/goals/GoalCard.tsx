import { FORM_TEXTS } from '../../constants/fields'
import { GOAL_KIND_LABELS, GOAL_STATUS_LABELS, GOAL_TEXTS } from '../../constants/goals'
import { type Goal, useDeleteGoal } from '../../hooks/useGoals'
import { formatCents, formatMonth, formatShare } from '../../lib/format'
import { Bars } from '../shared/Bars'
import { Button } from '../shared/Button'
import { ConfirmButton } from '../shared/ConfirmButton'
import styles from './GoalCard.module.css'

/** How a goal is going, and what a person does about it. */
export function GoalCard({
  goal,
  onEdit,
  onContribute,
  onHistory,
}: {
  readonly goal: Goal
  readonly onEdit: () => void
  readonly onContribute: () => void
  readonly onHistory: () => void
}) {
  const remove = useDeleteGoal()
  const isCompleted = goal.status === 'completed'
  return (
    <article className={styles.card} aria-label={goal.name}>
      <div className={styles.header}>
        <h3>{goal.name}</h3>
        <span className={styles.status} data-status={goal.status}>
          {GOAL_STATUS_LABELS[goal.status]}
        </span>
      </div>
      <p className={styles.kind}>{GOAL_KIND_LABELS[goal.kind]}</p>
      <Bars
        bars={[
          {
            key: goal.id,
            label: GOAL_TEXTS.savedOf(formatCents(goal.savedCents), formatCents(goal.targetCents)),
            value: formatShare(goal.progressBp),
            shareBp: goal.progressBp,
          },
        ]}
      />
      {!isCompleted && <Plan goal={goal} />}
      <div className={styles.actions}>
        {!isCompleted && (
          <Button aria-label={`${GOAL_TEXTS.contribute} ${goal.name}`} onClick={onContribute}>
            {GOAL_TEXTS.contribute}
          </Button>
        )}
        <Button kind="quiet" aria-label={GOAL_TEXTS.contributionsOf(goal.name)} onClick={onHistory}>
          {GOAL_TEXTS.contributions}
        </Button>
        <Button kind="quiet" aria-label={`${FORM_TEXTS.edit} ${goal.name}`} onClick={onEdit}>
          {FORM_TEXTS.edit}
        </Button>
        <ConfirmButton
          kind="quiet"
          label={FORM_TEXTS.delete}
          accessibleLabel={`${FORM_TEXTS.delete} ${goal.name}`}
          title={GOAL_TEXTS.deleteTitle}
          question={GOAL_TEXTS.deleteQuestion(goal.name)}
          confirm={FORM_TEXTS.delete}
          change={remove}
          input={goal.id}
        />
      </div>
    </article>
  )
}

/** What is left, and when the goal gets there. */
function Plan({ goal }: { readonly goal: Goal }) {
  const lines = [
    { label: GOAL_TEXTS.remaining, value: formatCents(goal.remainingCents) },
    { label: GOAL_TEXTS.monthly, value: formatCents(goal.monthlyCents) },
    {
      label: GOAL_TEXTS.deadline,
      value: goal.deadline === undefined ? GOAL_TEXTS.noDeadline : formatMonth(goal.deadline),
    },
    ...(goal.deadline === undefined
      ? []
      : [{ label: GOAL_TEXTS.required, value: formatCents(goal.requiredMonthlyCents) }]),
    {
      label: GOAL_TEXTS.projected,
      value:
        goal.projectedMonth === undefined
          ? GOAL_TEXTS.noProjection
          : formatMonth(goal.projectedMonth),
    },
  ]
  return (
    <dl className={styles.plan}>
      {lines.map(({ label, value }) => (
        <div key={label}>
          <dt>{label}</dt>
          <dd>{value}</dd>
        </div>
      ))}
    </dl>
  )
}
