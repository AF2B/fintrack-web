import { COMMITMENT_TEXTS } from '../../constants/commitments'
import { useCategories } from '../../hooks/useCategories'
import { useMonth } from '../../hooks/useMonth'
import { Loaded } from '../shared/Loaded'
import { PageTitle } from '../shared/PageTitle'
import { PlansPanel } from './PlansPanel'

/** What is already promised for the next months. */
export function CommitmentsPage() {
  const month = useMonth()
  const categories = useCategories()
  return (
    <>
      <PageTitle>{COMMITMENT_TEXTS.title}</PageTitle>
      <Loaded remote={month}>
        {(selection) => (
          <Loaded remote={categories}>
            {(list) => <PlansPanel month={selection.current} categories={list} />}
          </Loaded>
        )}
      </Loaded>
    </>
  )
}
