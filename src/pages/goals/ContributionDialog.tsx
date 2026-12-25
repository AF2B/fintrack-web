import { useState } from 'react'

import { GOAL_TEXTS } from '../../constants/goals'
import { useRequestKey } from '../../hooks/useChange'
import { type Goal, useContribute } from '../../hooks/useGoals'
import { AmountField, readCents } from '../shared/AmountField'
import { Dialog } from '../shared/Dialog'
import { Form } from '../shared/Form'

/** Puts money in a goal. */
export function ContributionDialog({
  goal,
  onClose,
}: {
  readonly goal: Goal
  readonly onClose: () => void
}) {
  const contribute = useContribute()
  const [isInvalid, setIsInvalid] = useState(false)
  // One per dialog: trying again after a failure never counts the money twice.
  const id = useRequestKey()

  const submit = (data: FormData) => {
    const amountCents = readCents(data, 'amount_cents')
    setIsInvalid(amountCents === undefined)
    if (amountCents !== undefined) {
      contribute.run({ goalId: goal.id, id, amountCents }, onClose)
    }
  }

  return (
    <Dialog title={GOAL_TEXTS.contributeTitle(goal.name)} onClose={onClose}>
      <Form
        onSubmit={submit}
        onCancel={onClose}
        isRunning={contribute.isRunning}
        failure={contribute.failure}
      >
        <AmountField
          name="amount_cents"
          initial={goal.monthlyCents === 0 ? undefined : goal.monthlyCents}
          invalid={isInvalid ? ['amount_cents'] : (contribute.failure?.fields ?? [])}
        />
      </Form>
    </Dialog>
  )
}
