import { useState } from 'react'

import { GOAL_KIND_LABELS, GOAL_LIMITS, GOAL_TEXTS } from '../../constants/goals'
import { useRequestKey } from '../../hooks/useChange'
import {
  type Goal,
  GOAL_KINDS,
  type GoalInput,
  useCreateGoal,
  useUpdateGoal,
} from '../../hooks/useGoals'
import { AmountField, readCents } from '../shared/AmountField'
import { Dialog } from '../shared/Dialog'
import { Field, Form, readText } from '../shared/Form'

/**
 * Creates a goal, or changes one.
 *
 * @param props.goal - what to change; missing for a new one
 */
export function GoalDialog({
  goal,
  onClose,
}: {
  readonly goal?: Goal
  readonly onClose: () => void
}) {
  const key = useRequestKey()
  // The goal may be refreshed behind the dialog, but not what was typed over it.
  const [seenSavedCents] = useState(goal?.savedCents ?? 0)
  const create = useCreateGoal()
  const update = useUpdateGoal()
  const [invalid, setInvalid] = useState<readonly string[]>([])
  const change = goal === undefined ? create : update

  const submit = (data: FormData) => {
    const typed = readGoal(data)
    setInvalid(typed.invalid)
    if (typed.goal === undefined) {
      return
    }
    if (goal === undefined) {
      create.run({ key, input: typed.goal }, onClose)
    } else {
      update.run({ id: goal.id, input: typed.goal, seenSavedCents }, onClose)
    }
  }

  return (
    <Dialog title={goal === undefined ? GOAL_TEXTS.add : GOAL_TEXTS.edit} onClose={onClose}>
      <Form
        onSubmit={submit}
        onCancel={onClose}
        isRunning={change.isRunning}
        failure={change.failure}
      >
        <GoalFields goal={goal} invalid={[...invalid, ...(change.failure?.fields ?? [])]} />
      </Form>
    </Dialog>
  )
}

function GoalFields({
  goal,
  invalid,
}: {
  readonly goal: Goal | undefined
  readonly invalid: readonly string[]
}) {
  return (
    <>
      <Field name="name" invalid={invalid}>
        {(control) => (
          <input {...control} required maxLength={GOAL_LIMITS.name} defaultValue={goal?.name} />
        )}
      </Field>
      <Field name="kind" invalid={invalid}>
        {(control) => (
          <select {...control} defaultValue={goal?.kind}>
            {GOAL_KINDS.map((kind) => (
              <option key={kind} value={kind}>
                {GOAL_KIND_LABELS[kind]}
              </option>
            ))}
          </select>
        )}
      </Field>
      <AmountField name="target_cents" initial={goal?.targetCents} invalid={invalid} />
      <AmountField name="saved_cents" initial={goal?.savedCents} optional invalid={invalid} />
      <AmountField name="monthly_cents" initial={goal?.monthlyCents} optional invalid={invalid} />
      <Field name="deadline" invalid={invalid}>
        {(control) => (
          <input
            {...control}
            type="month"
            pattern="\d{4}-\d{2}"
            placeholder={GOAL_TEXTS.deadlineHint}
            defaultValue={goal?.deadline}
          />
        )}
      </Field>
    </>
  )
}

/** Goal that was typed, or the fields that must change first. */
type TypedGoal = {
  readonly goal: GoalInput | undefined
  readonly invalid: readonly string[]
}

function readGoal(data: FormData): TypedGoal {
  const targetCents = readCents(data, 'target_cents')
  const savedCents = readCents(data, 'saved_cents')
  const monthlyCents = readCents(data, 'monthly_cents')
  const kind = GOAL_KINDS.find((code) => code === readText(data, 'kind'))
  if (
    targetCents === undefined ||
    savedCents === undefined ||
    monthlyCents === undefined ||
    kind === undefined
  ) {
    const amounts = {
      target_cents: targetCents,
      saved_cents: savedCents,
      monthly_cents: monthlyCents,
    }
    return {
      goal: undefined,
      invalid: Object.entries({ ...amounts, kind }).flatMap(([field, value]) =>
        value === undefined ? [field] : [],
      ),
    }
  }
  return {
    goal: {
      name: readText(data, 'name'),
      kind,
      targetCents,
      savedCents,
      monthlyCents,
      deadline: readText(data, 'deadline') || undefined,
    },
    invalid: [],
  }
}
