import { COMMITMENT_TEXTS } from '../../constants/commitments'
import { DIRECTION_SIGNS, ENTRY_TEXTS } from '../../constants/entries'
import { FIELD_LABELS, FORM_TEXTS } from '../../constants/fields'
import type { Category } from '../../hooks/useCategories'
import { type Recurring, useDeleteRecurring } from '../../hooks/useRecurring'
import { formatCents, formatMonth } from '../../lib/format'
import { AccountDetail } from '../shared/AccountDetail'
import { Button } from '../shared/Button'
import { categoryLabel } from '../shared/categoryLabel'
import { ConfirmButton } from '../shared/ConfirmButton'
import table from '../shared/Table.module.css'

/** Recurring entries, one per line. */
export function RecurringTable({
  recurring,
  categories,
  isApplying,
  onApply,
  onEdit,
}: {
  readonly recurring: readonly Recurring[]
  readonly categories: readonly Category[]
  readonly isApplying: boolean
  readonly onApply: (id: string) => void
  readonly onEdit: (item: Recurring) => void
}) {
  const remove = useDeleteRecurring()
  return (
    <div className={table.frame}>
      <table className={`${table.table} ${table.stacked}`}>
        <thead>
          <tr>
            <th scope="col">{FIELD_LABELS.description}</th>
            <th scope="col">{FIELD_LABELS.category}</th>
            <th scope="col">{FIELD_LABELS.day}</th>
            <th scope="col">{COMMITMENT_TEXTS.lastMonth}</th>
            <th scope="col" className={table.number}>
              {FIELD_LABELS.amount_cents}
            </th>
            <th scope="col" className={table.actions}>
              {ENTRY_TEXTS.actions}
            </th>
          </tr>
        </thead>
        <tbody>
          {recurring.map((item) => (
            <tr key={item.id}>
              <td className={table.words}>
                {item.description}
                {item.note !== '' && <span className={table.detail}>{item.note}</span>}
              </td>
              <td data-label={FIELD_LABELS.category}>
                {categoryLabel(categories, item.category)}
                <AccountDetail id={item.account} />
              </td>
              <td data-label={FIELD_LABELS.day} className={table.muted}>
                {COMMITMENT_TEXTS.day(item.day)}
              </td>
              <td data-label={COMMITMENT_TEXTS.lastMonth} className={table.muted}>
                {item.lastMonth === undefined
                  ? COMMITMENT_TEXTS.never
                  : formatMonth(item.lastMonth)}
              </td>
              <td data-label={FIELD_LABELS.amount_cents} className={table.number}>
                {DIRECTION_SIGNS[item.direction]} {formatCents(item.amountCents)}
              </td>
              <td className={table.actions}>
                <Button
                  kind="quiet"
                  aria-label={`${COMMITMENT_TEXTS.apply} ${item.description}`}
                  disabled={isApplying}
                  onClick={() => onApply(item.id)}
                >
                  {COMMITMENT_TEXTS.apply}
                </Button>
                <Button
                  kind="quiet"
                  aria-label={`${FORM_TEXTS.edit} ${item.description}`}
                  onClick={() => onEdit(item)}
                >
                  {FORM_TEXTS.edit}
                </Button>
                <ConfirmButton
                  kind="quiet"
                  label={FORM_TEXTS.delete}
                  accessibleLabel={`${FORM_TEXTS.delete} ${item.description}`}
                  title={COMMITMENT_TEXTS.deleteRecurringTitle}
                  question={COMMITMENT_TEXTS.deleteRecurringQuestion(item.description)}
                  confirm={FORM_TEXTS.delete}
                  change={remove}
                  input={item.id}
                />
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}
