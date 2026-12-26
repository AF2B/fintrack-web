import { ENTRY_TEXTS } from '../../constants/entries'
import { FIELD_LABELS, FORM_TEXTS } from '../../constants/fields'
import { GOAL_TEXTS } from '../../constants/goals'
import {
  type Goal,
  type MadeContribution,
  useContributions,
  useDeleteContribution,
} from '../../hooks/useGoals'
import { formatCents, formatDate } from '../../lib/format'
import { Button } from '../shared/Button'
import { ConfirmButton } from '../shared/ConfirmButton'
import { Dialog } from '../shared/Dialog'
import { Loaded } from '../shared/Loaded'
import table from '../shared/Table.module.css'
import styles from './ContributionsDialog.module.css'

/** Lists the money put in a goal, and takes back what was a mistake. */
export function ContributionsDialog({
  goal,
  onClose,
}: {
  readonly goal: Goal
  readonly onClose: () => void
}) {
  const contributions = useContributions(goal.id)
  return (
    <Dialog title={GOAL_TEXTS.contributionsOf(goal.name)} onClose={onClose}>
      <Loaded remote={contributions}>
        {(list) =>
          list.length === 0 ? (
            <p className={table.empty}>{GOAL_TEXTS.noContributions}</p>
          ) : (
            <Lines contributions={list} />
          )
        }
      </Loaded>
      <div className={styles.buttons}>
        <Button onClick={onClose}>{FORM_TEXTS.close}</Button>
      </div>
    </Dialog>
  )
}

function Lines({ contributions }: { readonly contributions: readonly MadeContribution[] }) {
  const remove = useDeleteContribution()
  return (
    <div className={`${table.frame} ${styles.lines}`}>
      <table className={table.table}>
        <thead>
          <tr>
            <th scope="col">{FIELD_LABELS.date}</th>
            <th scope="col" className={table.number}>
              {FIELD_LABELS.amount_cents}
            </th>
            <th scope="col" className={table.actions}>
              {ENTRY_TEXTS.actions}
            </th>
          </tr>
        </thead>
        <tbody>
          {contributions.map((contribution) => {
            const amount = formatCents(contribution.amountCents)
            const date = formatDate(contribution.date)
            return (
              <tr key={contribution.id}>
                <td className={table.date}>{date}</td>
                <td className={table.number}>{amount}</td>
                <td className={table.actions}>
                  <ConfirmButton
                    kind="quiet"
                    label={FORM_TEXTS.delete}
                    accessibleLabel={GOAL_TEXTS.contributionOf(amount, date)}
                    title={GOAL_TEXTS.deleteContributionTitle}
                    question={GOAL_TEXTS.deleteContributionQuestion(amount, date)}
                    confirm={FORM_TEXTS.delete}
                    change={remove}
                    input={contribution}
                  />
                </td>
              </tr>
            )
          })}
        </tbody>
      </table>
    </div>
  )
}
