import { GOAL_TEXTS } from '../../constants/goals'
import { PageTitle } from '../shared/PageTitle'
import { GoalsPanel } from './GoalsPanel'

/** What a person saves for. */
export function GoalsPage() {
  return (
    <>
      <PageTitle>{GOAL_TEXTS.title}</PageTitle>
      <GoalsPanel />
    </>
  )
}
