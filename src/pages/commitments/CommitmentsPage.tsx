import { COMMITMENT_TEXTS } from '../../constants/commitments'
import { type Category, useCategories } from '../../hooks/useCategories'
import { type MonthSelection, useMonth } from '../../hooks/useMonth'
import { Loaded } from '../shared/Loaded'
import { MonthPicker } from '../shared/MonthPicker'
import { PageTitle } from '../shared/PageTitle'
import { ForecastPanel } from './ForecastPanel'
import { PlansPanel } from './PlansPanel'
import { RecurringPanel } from './RecurringPanel'

/** What is already promised for the next months. */
export function CommitmentsPage() {
  const month = useMonth()
  const categories = useCategories()
  return (
    <Loaded remote={month}>
      {(selection) => (
        <Loaded remote={categories}>
          {(list) => <Commitments selection={selection} categories={list} />}
        </Loaded>
      )}
    </Loaded>
  )
}

function Commitments({
  selection,
  categories,
}: {
  readonly selection: MonthSelection
  readonly categories: readonly Category[]
}) {
  return (
    <>
      <PageTitle actions={<MonthPicker selection={selection} />}>
        {COMMITMENT_TEXTS.title}
      </PageTitle>
      <PlansPanel month={selection.month} categories={categories} />
      {/* The key forgets the result of another month. */}
      <RecurringPanel key={selection.month} month={selection.month} categories={categories} />
      <ForecastPanel />
    </>
  )
}
