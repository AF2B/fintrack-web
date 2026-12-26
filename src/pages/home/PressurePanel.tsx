import { BUDGET_TEXTS } from '../../constants/budgets'
import { type Budget, useBudgets } from '../../hooks/useBudgets'
import { Bars } from '../shared/Bars'
import { budgetBar } from '../shared/budgetBar'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'

/**
 * Budgets that are almost gone, or already passed. Silent when there is none.
 *
 * @param props.onChoose - shows the entries of a category
 */
export function PressurePanel({
  month,
  onChoose,
}: {
  readonly month: string
  readonly onChoose: (category: string) => void
}) {
  const budgets = useBudgets(month)
  if (budgets.status === 'success' && !budgets.data.budgets.some(isUnderPressure)) {
    return null
  }
  return (
    <Panel title={BUDGET_TEXTS.pressure}>
      <Loaded remote={budgets}>
        {(data) => (
          <Bars bars={data.budgets.filter(isUnderPressure).map(budgetBar)} onChoose={onChoose} />
        )}
      </Loaded>
    </Panel>
  )
}

function isUnderPressure({ status }: Budget): boolean {
  switch (status) {
    case 'warning':
    case 'over':
      return true
    case 'none':
    case 'ok':
      return false
    default:
      return status satisfies never
  }
}
