import { useState } from 'react'

import { BUDGET_STATUS_LABELS, BUDGET_TEXTS } from '../../constants/budgets'
import { ENTRY_TEXTS } from '../../constants/entries'
import { FIELD_LABELS } from '../../constants/fields'
import {
  type Budget,
  type BudgetsSummary,
  useBudgets,
  useCopyBudgets,
} from '../../hooks/useBudgets'
import { type MonthSelection, useMonth } from '../../hooks/useMonth'
import { formatCents, formatShare } from '../../lib/format'
import { Button } from '../shared/Button'
import { FailureNote } from '../shared/FailureNote'
import { Figures } from '../shared/Figures'
import { Loaded } from '../shared/Loaded'
import { MonthPicker } from '../shared/MonthPicker'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'
import { BudgetDialog } from './BudgetDialog'
import styles from './BudgetsPanel.module.css'

/** Limit of every category in a month, and what is left. */
export function BudgetsPanel() {
  const month = useMonth()
  return <Loaded remote={month}>{(selection) => <Budgets selection={selection} />}</Loaded>
}

function Budgets({ selection }: { readonly selection: MonthSelection }) {
  const { month } = selection
  const budgets = useBudgets(month)
  const copy = useCopyBudgets()
  // A failed copy is about its month, and says nothing about the next one.
  const [copied, setCopied] = useState<string>()
  const [edited, setEdited] = useState<{ readonly month: string; readonly budget: Budget }>()
  const repeat = () => {
    setCopied(month)
    copy.run(month)
  }
  return (
    <Panel
      title={BUDGET_TEXTS.title}
      actions={
        <>
          <MonthPicker selection={selection} />
          <Button disabled={copy.isRunning} onClick={repeat}>
            {BUDGET_TEXTS.copy}
          </Button>
        </>
      }
    >
      {copy.failure !== undefined && copied === month && <FailureNote failure={copy.failure} />}
      <Loaded remote={budgets}>
        {(data) => (
          <>
            {data.summary.limitCents > 0 && <Totals summary={data.summary} />}
            <BudgetTable budgets={data.budgets} onEdit={(budget) => setEdited({ month, budget })} />
          </>
        )}
      </Loaded>
      {edited !== undefined && <BudgetDialog {...edited} onClose={() => setEdited(undefined)} />}
    </Panel>
  )
}

function Totals({ summary }: { readonly summary: BudgetsSummary }) {
  return (
    <Figures
      label={BUDGET_TEXTS.totals}
      figures={[
        { label: BUDGET_TEXTS.available, value: formatCents(summary.remainingCents) },
        { label: BUDGET_TEXTS.totalLimit, value: formatCents(summary.limitCents) },
        { label: BUDGET_TEXTS.spent, value: formatCents(summary.spentCents) },
        { label: BUDGET_TEXTS.unplanned, value: formatCents(summary.unplannedCents) },
      ]}
    />
  )
}

function BudgetTable({
  budgets,
  onEdit,
}: {
  readonly budgets: readonly Budget[]
  readonly onEdit: (budget: Budget) => void
}) {
  return (
    <div className={table.frame}>
      <table className={`${table.table} ${table.stacked}`}>
        <thead>
          <tr>
            <th scope="col">{FIELD_LABELS.category}</th>
            <th scope="col" className={table.number}>
              {BUDGET_TEXTS.limit}
            </th>
            <th scope="col" className={table.number}>
              {BUDGET_TEXTS.spent}
            </th>
            <th scope="col" className={table.number}>
              {BUDGET_TEXTS.available}
            </th>
            <th scope="col" className={table.number}>
              {BUDGET_TEXTS.used}
            </th>
            <th scope="col" className={table.actions}>
              {ENTRY_TEXTS.actions}
            </th>
          </tr>
        </thead>
        <tbody>
          {budgets.map((budget) => (
            <BudgetRow key={budget.category.id} budget={budget} onEdit={() => onEdit(budget)} />
          ))}
        </tbody>
      </table>
    </div>
  )
}

function BudgetRow({ budget, onEdit }: { readonly budget: Budget; readonly onEdit: () => void }) {
  const { category, status } = budget
  const limited = (value: string) => (status === 'none' ? BUDGET_TEXTS.noLimit : value)
  return (
    <tr>
      <td>
        {`${category.icon} ${category.label}`}
        <span className={status === 'over' ? styles.over : table.detail}>
          {BUDGET_STATUS_LABELS[status]}
        </span>
      </td>
      <td data-label={BUDGET_TEXTS.limit} className={table.number}>
        {limited(formatCents(budget.limitCents))}
      </td>
      <td data-label={BUDGET_TEXTS.spent} className={table.number}>
        {formatCents(budget.spentCents)}
      </td>
      <td data-label={BUDGET_TEXTS.available} className={table.number}>
        {limited(formatCents(budget.remainingCents))}
      </td>
      <td data-label={BUDGET_TEXTS.used} className={table.number}>
        {limited(formatShare(budget.usedBp))}
      </td>
      <td className={table.actions}>
        <Button kind="quiet" aria-label={`${BUDGET_TEXTS.set} ${category.label}`} onClick={onEdit}>
          {BUDGET_TEXTS.set}
        </Button>
      </td>
    </tr>
  )
}
