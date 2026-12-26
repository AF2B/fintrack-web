import { getJson, sendJson } from './client'
import { type Json, list, oneOf, optional, record, text, whole } from './decode'

/** Kinds of goal, with the codes of the services. */
export const GOAL_KINDS = ['reserva', 'compra', 'divida', 'investimento'] as const

/** What the money is for. */
export type GoalKind = (typeof GOAL_KINDS)[number]

const GOAL_STATUSES = ['completed', 'overdue', 'at_risk', 'attention', 'in_progress'] as const

/** How a goal is going. */
export type GoalStatus = (typeof GOAL_STATUSES)[number]

/** What a person types about a goal. */
export type GoalInput = {
  readonly name: string
  readonly kind: GoalKind
  readonly targetCents: number
  readonly savedCents: number
  readonly monthlyCents: number
  readonly deadline: string | undefined
}

/** Goal, with what derives from it. */
export type Goal = GoalInput & {
  readonly id: string
  readonly remainingCents: number
  readonly progressBp: number
  /** Month when the monthly amount completes the goal, if it ever does. */
  readonly projectedMonth: string | undefined
  /** What completes the goal in time. */
  readonly requiredMonthlyCents: number
  readonly status: GoalStatus
}

/** Totals of every goal. */
export type GoalsSummary = {
  readonly count: number
  readonly completed: number
  readonly atRisk: number
  readonly targetCents: number
  readonly savedCents: number
  readonly remainingCents: number
  readonly monthlyCents: number
}

/** Every goal, and their totals. */
export type Goals = { readonly goals: readonly Goal[]; readonly summary: GoalsSummary }

/** Money put in a goal. */
export type Contribution = {
  readonly goalId: string
  /** Chosen by who sends it: sending it twice counts once. */
  readonly id: string
  readonly amountCents: number
}

/** Reads the goals. */
export async function fetchGoals(signal: AbortSignal): Promise<Goals> {
  const source = record(await getJson('/goals', signal), 'goals')
  return {
    goals: list(source['goals'], 'goals', parseGoal),
    summary: parseSummary(record(source['summary'], 'summary')),
  }
}

/** Creates a goal. Sending it again with the same key creates nothing. */
export async function createGoal(request: {
  readonly key: string
  readonly input: GoalInput
}): Promise<void> {
  await sendJson('POST', '/goals', toBody(request.input), request.key)
}

/** Changes a goal. */
export async function updateGoal(change: {
  readonly id: string
  readonly input: GoalInput
  /** Saved amount that was on the screen: the server refuses to undo another one. */
  readonly seenSavedCents: number
}): Promise<void> {
  const body = { ...toBody(change.input), seen_saved_cents: change.seenSavedCents }
  await sendJson('PUT', `/goals/${change.id}`, body)
}

/** Deletes a goal, with its contributions. */
export async function deleteGoal(id: string): Promise<void> {
  await sendJson('DELETE', `/goals/${id}`)
}

/** Puts money in a goal. What passes the target is left out. */
export async function contribute({ goalId, id, amountCents }: Contribution): Promise<void> {
  await sendJson('PUT', `/goals/${goalId}/contributions/${id}`, { amount_cents: amountCents })
}

/** Contribution that the goal has. */
export type MadeContribution = Contribution & { readonly date: string }

/** Reads the contributions of a goal, the latest first. */
export async function fetchContributions(
  goalId: string,
  signal: AbortSignal,
): Promise<readonly MadeContribution[]> {
  const answer = await getJson(`/goals/${goalId}/contributions`, signal)
  return list(answer, 'contributions', (value) => {
    const source = record(value, 'contribution')
    return {
      goalId,
      id: text(source, 'id'),
      amountCents: whole(source, 'amount_cents'),
      date: text(source, 'date'),
    }
  })
}

/** Takes the money of a contribution out of its goal. */
export async function deleteContribution({ goalId, id }: Contribution): Promise<void> {
  await sendJson('DELETE', `/goals/${goalId}/contributions/${id}`)
}

/** Address of the file with every goal and budget. */
export const GOALS_FILE_PATH = '/goals/file'

/** Reads goals and budgets from a file: all of them, or none. */
export async function importGoals(files: readonly File[]): Promise<void> {
  await sendJson('POST', GOALS_FILE_PATH, files[0])
}

function toBody(input: GoalInput): Json {
  return {
    name: input.name,
    kind: input.kind,
    target_cents: input.targetCents,
    saved_cents: input.savedCents,
    monthly_cents: input.monthlyCents,
    deadline: input.deadline ?? null,
  }
}

function parseGoal(value: unknown): Goal {
  const source = record(value, 'goal')
  return {
    id: text(source, 'id'),
    name: text(source, 'name'),
    kind: oneOf(source, 'kind', GOAL_KINDS),
    targetCents: whole(source, 'target_cents'),
    savedCents: whole(source, 'saved_cents'),
    monthlyCents: whole(source, 'monthly_cents'),
    deadline: optional(source, 'deadline', text),
    remainingCents: whole(source, 'remaining_cents'),
    progressBp: whole(source, 'progress_bp'),
    projectedMonth: optional(source, 'projected_month', text),
    requiredMonthlyCents: whole(source, 'required_monthly_cents'),
    status: oneOf(source, 'status', GOAL_STATUSES),
  }
}

function parseSummary(source: Json): GoalsSummary {
  return {
    count: whole(source, 'count'),
    completed: whole(source, 'completed'),
    atRisk: whole(source, 'at_risk'),
    targetCents: whole(source, 'target_cents'),
    savedCents: whole(source, 'saved_cents'),
    remainingCents: whole(source, 'remaining_cents'),
    monthlyCents: whole(source, 'monthly_cents'),
  }
}
