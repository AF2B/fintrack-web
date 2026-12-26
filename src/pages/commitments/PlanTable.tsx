import { COMMITMENT_TEXTS } from '../../constants/commitments'
import { ENTRY_TEXTS } from '../../constants/entries'
import { FIELD_LABELS, FORM_TEXTS } from '../../constants/fields'
import type { Category } from '../../hooks/useCategories'
import {
  type Plan,
  useAnticipatePlan,
  useDeletePlan,
  useSettlePlan,
} from '../../hooks/useInstallments'
import { formatCents, formatMonth } from '../../lib/format'
import { AccountDetail } from '../shared/AccountDetail'
import { categoryLabel } from '../shared/categoryLabel'
import { ConfirmButton } from '../shared/ConfirmButton'
import table from '../shared/Table.module.css'

/** Open plans, one per line. */
export function PlanTable({
  plans,
  categories,
}: {
  readonly plans: readonly Plan[]
  readonly categories: readonly Category[]
}) {
  return (
    <div className={table.frame}>
      <table className={`${table.table} ${table.stacked}`}>
        <thead>
          <tr>
            <th scope="col">{FIELD_LABELS.description}</th>
            <th scope="col">{FIELD_LABELS.category}</th>
            <th scope="col">{FIELD_LABELS.installments}</th>
            <th scope="col">{COMMITMENT_TEXTS.next}</th>
            <th scope="col" className={table.number}>
              {COMMITMENT_TEXTS.remaining}
            </th>
            <th scope="col" className={table.actions}>
              {ENTRY_TEXTS.actions}
            </th>
          </tr>
        </thead>
        <tbody>
          {plans.map((plan) => (
            <tr key={plan.id}>
              <td className={table.words}>{plan.description}</td>
              <td data-label={FIELD_LABELS.category}>
                {categoryLabel(categories, plan.category)}
                <AccountDetail id={plan.account} />
              </td>
              <td data-label={FIELD_LABELS.installments} className={table.muted}>
                {COMMITMENT_TEXTS.paid(plan.paidCount, plan.count)}
              </td>
              <td data-label={COMMITMENT_TEXTS.next}>
                {formatCents(plan.nextAmountCents)}
                <span className={table.detail}>{formatMonth(plan.nextMonth)}</span>
              </td>
              <td data-label={COMMITMENT_TEXTS.remaining} className={table.number}>
                {formatCents(plan.remainingCents)}
                <span className={table.detail}>{formatCents(plan.totalCents)}</span>
              </td>
              <td className={table.actions}>
                <PlanActions plan={plan} />
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}

function PlanActions({ plan }: { readonly plan: Plan }) {
  const { id, description } = plan
  const anticipate = useAnticipatePlan()
  const settle = useSettlePlan()
  const remove = useDeletePlan()
  return (
    <>
      <ConfirmButton
        kind="quiet"
        label={COMMITMENT_TEXTS.anticipate}
        accessibleLabel={`${COMMITMENT_TEXTS.anticipate} ${description}`}
        title={COMMITMENT_TEXTS.anticipateTitle}
        question={COMMITMENT_TEXTS.anticipateQuestion(description)}
        confirm={COMMITMENT_TEXTS.anticipate}
        change={anticipate}
        input={plan}
      />
      <ConfirmButton
        kind="quiet"
        label={COMMITMENT_TEXTS.settle}
        accessibleLabel={`${COMMITMENT_TEXTS.settle} ${description}`}
        title={COMMITMENT_TEXTS.settleTitle}
        question={COMMITMENT_TEXTS.settleQuestion(description)}
        confirm={COMMITMENT_TEXTS.settle}
        change={settle}
        input={id}
      />
      <ConfirmButton
        kind="quiet"
        label={FORM_TEXTS.delete}
        accessibleLabel={`${FORM_TEXTS.delete} ${description}`}
        title={COMMITMENT_TEXTS.deletePlanTitle}
        question={COMMITMENT_TEXTS.deletePlanQuestion(description)}
        confirm={FORM_TEXTS.delete}
        change={remove}
        input={id}
      />
    </>
  )
}
