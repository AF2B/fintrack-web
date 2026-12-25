import { BUDGET_TEXTS } from '../../constants/budgets'
import { type Budget, useBudgets } from '../../hooks/useBudgets'
import { Bars } from '../shared/Bars'
import { budgetBar } from '../shared/budgetBar'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'

/** Budgets that are almost gone, or already passed. Silent when there is none. */
export function PressurePanel({ month }: { readonly month: string }) {
  const budgets = useBudgets(month)
  if (budgets.status === 'success' && !budgets.data.some(isUnderPressure)) {
    return null
  }
  return (
    <Panel title={BUDGET_TEXTS.pressure}>
      <Loaded remote={budgets}>
        {(list) => <Bars bars={list.filter(isUnderPressure).map(budgetBar)} />}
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
