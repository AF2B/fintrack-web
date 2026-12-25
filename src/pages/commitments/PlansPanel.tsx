import { useState } from 'react'

import { COMMITMENT_TEXTS } from '../../constants/commitments'
import type { Category } from '../../hooks/useCategories'
import { type Plans, usePlans } from '../../hooks/useInstallments'
import { formatCents } from '../../lib/format'
import { Button } from '../shared/Button'
import { Figures } from '../shared/Figures'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'
import styles from './PlansPanel.module.css'
import { PlanTable } from './PlanTable'
import { PurchaseDialog } from './PurchaseDialog'

/**
 * Purchases split over months.
 *
 * @param props.month - month where a new purchase starts
 */
export function PlansPanel({
  month,
  categories,
}: {
  readonly month: string
  readonly categories: readonly Category[]
}) {
  const plans = usePlans()
  const [isAdding, setIsAdding] = useState(false)
  return (
    <Panel
      title={COMMITMENT_TEXTS.plans}
      actions={<Button onClick={() => setIsAdding(true)}>{COMMITMENT_TEXTS.addPlan}</Button>}
    >
      <Loaded remote={plans}>
        {(data) =>
          data.plans.length === 0 ? (
            <p className={table.empty}>{COMMITMENT_TEXTS.noPlans}</p>
          ) : (
            <div className={styles.plans}>
              <Totals plans={data} />
              <PlanTable plans={data.plans} categories={categories} />
            </div>
          )
        }
      </Loaded>
      {isAdding && (
        <PurchaseDialog month={month} categories={categories} onClose={() => setIsAdding(false)} />
      )}
    </Panel>
  )
}

function Totals({ plans }: { readonly plans: Plans }) {
  return (
    <Figures
      label={COMMITMENT_TEXTS.totals}
      figures={[
        { label: COMMITMENT_TEXTS.committed, value: formatCents(plans.committedCents) },
        {
          label: COMMITMENT_TEXTS.committedSoon(plans.soonMonths),
          value: formatCents(plans.committedSoonCents),
        },
      ]}
    />
  )
}
