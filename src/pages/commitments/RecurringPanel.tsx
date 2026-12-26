import { useState } from 'react'

import { COMMITMENT_TEXTS } from '../../constants/commitments'
import type { Category } from '../../hooks/useCategories'
import {
  type Recurring,
  useApplyRecurring,
  useRecurring,
  useRecurringSummary,
} from '../../hooks/useRecurring'
import { formatCents } from '../../lib/format'
import { Button } from '../shared/Button'
import { FailureNote } from '../shared/FailureNote'
import { Figures } from '../shared/Figures'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'
import { RecurringDialog } from '../shared/RecurringDialog'
import { RecurringTable } from './RecurringTable'

/** Dialog that is open: for a new recurring entry, or for one that exists. */
type Editing = { readonly recurring: Recurring | undefined }

/**
 * Entries that repeat every month.
 *
 * @param props.month - month that receives the entries
 */
export function RecurringPanel({
  month,
  categories,
}: {
  readonly month: string
  readonly categories: readonly Category[]
}) {
  const recurring = useRecurring()
  const apply = useApplyRecurring()
  const [editing, setEditing] = useState<Editing>()
  const [created, setCreated] = useState<number>()
  const applyTo = (id?: string) => {
    setCreated(undefined)
    apply.run(id === undefined ? { month } : { month, id }, setCreated)
  }

  return (
    <Panel
      title={COMMITMENT_TEXTS.recurring}
      actions={
        <>
          <output>{created !== undefined && COMMITMENT_TEXTS.applied(created)}</output>
          <Button disabled={apply.isRunning} onClick={() => applyTo()}>
            {COMMITMENT_TEXTS.applyAll}
          </Button>
          <Button onClick={() => setEditing({ recurring: undefined })}>
            {COMMITMENT_TEXTS.addRecurring}
          </Button>
        </>
      }
    >
      {apply.failure !== undefined && <FailureNote failure={apply.failure} />}
      <Loaded remote={recurring}>
        {(list) =>
          list.length === 0 ? (
            <p className={table.empty}>{COMMITMENT_TEXTS.noRecurring}</p>
          ) : (
            <>
              <Totals />
              <RecurringTable
                recurring={list}
                categories={categories}
                isApplying={apply.isRunning}
                onApply={applyTo}
                onEdit={(item) => setEditing({ recurring: item })}
              />
            </>
          )
        }
      </Loaded>
      {editing !== undefined && (
        <RecurringDialog
          recurring={editing.recurring}
          categories={categories}
          onClose={() => setEditing(undefined)}
        />
      )}
    </Panel>
  )
}

function Totals() {
  return (
    <Loaded remote={useRecurringSummary()}>
      {(summary) => (
        <Figures
          label={COMMITMENT_TEXTS.everyMonth}
          figures={[
            { label: COMMITMENT_TEXTS.isLeft, value: formatCents(summary.balanceCents) },
            { label: COMMITMENT_TEXTS.comesIn, value: formatCents(summary.incomeCents) },
            { label: COMMITMENT_TEXTS.goesOut, value: formatCents(summary.expenseCents) },
          ]}
        />
      )}
    </Loaded>
  )
}
