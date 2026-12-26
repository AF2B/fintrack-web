import { CHANGE_TEXTS, HIGHLIGHTED_CHANGES } from '../../constants/changes'
import { DIRECTION_SIGNS } from '../../constants/entries'
import { FIELD_LABELS } from '../../constants/fields'
import type { Category } from '../../hooks/useCategories'
import { type Changes, useChanges } from '../../hooks/useChanges'
import { dayOf, formatCents, formatMonth } from '../../lib/format'
import { categoryLabel } from '../shared/categoryLabel'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'

/** What changed since the month before. Silent when there is nothing to compare with. */
export function ChangesPanel({
  month,
  categories,
}: {
  readonly month: string
  readonly categories: readonly Category[]
}) {
  const changes = useChanges(month)
  if (changes.status === 'success' && !isComparable(changes.data)) {
    return null
  }
  return (
    <Panel title={CHANGE_TEXTS.title}>
      <Loaded remote={changes}>
        {(data) => (
          <>
            <p>
              {summary(data)}
              {data.until !== undefined && ` ${CHANGE_TEXTS.until(dayOf(data.until))}`}
            </p>
            {data.categories.length > 0 && <ChangeTable changes={data} categories={categories} />}
          </>
        )}
      </Loaded>
    </Panel>
  )
}

function ChangeTable({
  changes,
  categories,
}: {
  readonly changes: Changes
  readonly categories: readonly Category[]
}) {
  return (
    <div className={table.frame}>
      <table className={`${table.table} ${table.stacked}`}>
        <thead>
          <tr>
            <th scope="col">{FIELD_LABELS.category}</th>
            <th scope="col" className={table.number}>
              {CHANGE_TEXTS.previousMonth}
            </th>
            <th scope="col" className={table.number}>
              {CHANGE_TEXTS.thisMonth}
            </th>
            <th scope="col" className={table.number}>
              {CHANGE_TEXTS.difference}
            </th>
          </tr>
        </thead>
        <tbody>
          {changes.categories.slice(0, HIGHLIGHTED_CHANGES).map((change) => (
            <tr key={change.category}>
              <td>{categoryLabel(categories, change.category)}</td>
              <td data-label={CHANGE_TEXTS.previousMonth} className={table.number}>
                {formatCents(change.previousCents)}
              </td>
              <td data-label={CHANGE_TEXTS.thisMonth} className={table.number}>
                {formatCents(change.totalCents)}
              </td>
              <td data-label={CHANGE_TEXTS.difference} className={table.number}>
                {formatDifference(change.differenceCents)}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}

/** Without expenses on one of the sides, the comparison would only repeat the other. */
function isComparable({ expense }: Changes): boolean {
  return expense.totalCents > 0 && expense.previousCents > 0
}

function summary({ expense, previousMonth }: Changes): string {
  const month = formatMonth(previousMonth)
  const amount = formatCents(Math.abs(expense.differenceCents))
  if (expense.differenceCents === 0) {
    return CHANGE_TEXTS.same(month)
  }
  return expense.differenceCents > 0
    ? CHANGE_TEXTS.more(amount, month)
    : CHANGE_TEXTS.less(amount, month)
}

function formatDifference(cents: number): string {
  const sign = cents > 0 ? DIRECTION_SIGNS.entrada : DIRECTION_SIGNS.saida
  return `${sign} ${formatCents(Math.abs(cents))}`
}
