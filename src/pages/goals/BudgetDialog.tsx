import { useState } from 'react'

import { BUDGET_TEXTS } from '../../constants/budgets'
import { type Budget, useSetBudget } from '../../hooks/useBudgets'
import { AmountField, readCents } from '../shared/AmountField'
import { Dialog } from '../shared/Dialog'
import { Form } from '../shared/Form'
import styles from './BudgetDialog.module.css'

/** Chooses the limit of a category in a month. */
export function BudgetDialog({
  month,
  budget: { category, limitCents },
  onClose,
}: {
  readonly month: string
  readonly budget: Budget
  readonly onClose: () => void
}) {
  const save = useSetBudget()
  const [isInvalid, setIsInvalid] = useState(false)

  const submit = (data: FormData) => {
    const typed = readCents(data, 'limit_cents')
    setIsInvalid(typed === undefined)
    if (typed !== undefined) {
      save.run({ month, category: category.id, limitCents: typed }, onClose)
    }
  }

  return (
    <Dialog title={BUDGET_TEXTS.setTitle(category.label)} onClose={onClose}>
      <p className={styles.note}>{BUDGET_TEXTS.removeNote}</p>
      <Form onSubmit={submit} onCancel={onClose} isRunning={save.isRunning} failure={save.failure}>
        <AmountField
          name="limit_cents"
          initial={limitCents === 0 ? undefined : limitCents}
          optional
          invalid={isInvalid ? ['limit_cents'] : (save.failure?.fields ?? [])}
        />
      </Form>
    </Dialog>
  )
}
