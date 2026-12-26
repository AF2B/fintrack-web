import { ACCOUNT_TEXTS } from '../../constants/accounts'
import { ENTRY_TEXTS } from '../../constants/entries'
import { FIELD_LABELS, FORM_TEXTS } from '../../constants/fields'
import { type Account, useRemoveAccount } from '../../hooks/useAccounts'
import { formatCents } from '../../lib/format'
import { Button } from '../shared/Button'
import { ConfirmButton } from '../shared/ConfirmButton'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'

/** Accounts in use, with what each one has. */
export function AccountsPanel({
  accounts,
  onEdit,
}: {
  readonly accounts: readonly Account[]
  readonly onEdit: (account: Account) => void
}) {
  const remove = useRemoveAccount()
  if (accounts.length === 0) {
    return (
      <Panel title={ACCOUNT_TEXTS.accounts}>
        <p className={table.empty}>{ACCOUNT_TEXTS.empty}</p>
      </Panel>
    )
  }
  return (
    <Panel title={ACCOUNT_TEXTS.accounts}>
      <p>{ACCOUNT_TEXTS.note}</p>
      <div className={table.frame}>
        <table className={`${table.table} ${table.stacked}`}>
          <thead>
            <tr>
              <th scope="col">{FIELD_LABELS.name}</th>
              <th scope="col" className={table.number}>
                {ACCOUNT_TEXTS.balance}
              </th>
              <th scope="col" className={table.number}>
                {ACCOUNT_TEXTS.initial}
              </th>
              <th scope="col" className={table.actions}>
                {ENTRY_TEXTS.actions}
              </th>
            </tr>
          </thead>
          <tbody>
            {accounts.map((account) => (
              <tr key={account.id}>
                <th scope="row">
                  {account.name}
                  {account.card !== undefined && (
                    <span className={table.detail}>
                      {ACCOUNT_TEXTS.cardDays(account.card.closingDay, account.card.dueDay)}
                    </span>
                  )}
                </th>
                <td data-label={ACCOUNT_TEXTS.balance} className={table.number}>
                  {formatCents(account.balanceCents)}
                </td>
                <td data-label={ACCOUNT_TEXTS.initial} className={table.number}>
                  {formatCents(account.initialCents)}
                </td>
                <td className={table.actions}>
                  <Button
                    kind="quiet"
                    aria-label={`${FORM_TEXTS.edit} ${account.name}`}
                    onClick={() => onEdit(account)}
                  >
                    {FORM_TEXTS.edit}
                  </Button>
                  <ConfirmButton
                    kind="quiet"
                    label={FORM_TEXTS.delete}
                    accessibleLabel={`${FORM_TEXTS.delete} ${account.name}`}
                    title={ACCOUNT_TEXTS.deleteTitle}
                    question={ACCOUNT_TEXTS.deleteQuestion(account.name)}
                    confirm={FORM_TEXTS.delete}
                    change={remove}
                    input={account.id}
                  />
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </Panel>
  )
}
