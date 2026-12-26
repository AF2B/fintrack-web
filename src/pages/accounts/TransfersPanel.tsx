import { ACCOUNT_TEXTS } from '../../constants/accounts'
import { ENTRY_TEXTS } from '../../constants/entries'
import { FIELD_LABELS, FORM_TEXTS } from '../../constants/fields'
import {
  type Account,
  type Transfer,
  useDeleteTransfer,
  useTransfers,
} from '../../hooks/useAccounts'
import { formatCents, formatDate } from '../../lib/format'
import { accountName } from '../shared/accountName'
import { Button } from '../shared/Button'
import { ConfirmButton } from '../shared/ConfirmButton'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'

/**
 * Latest transfers, one per line.
 *
 * @param props.accounts - every account, the removed ones included
 * @param props.onEdit - opens a transfer to correct it
 */
export function TransfersPanel({
  accounts,
  onEdit,
}: {
  readonly accounts: readonly Account[]
  readonly onEdit: (transfer: Transfer) => void
}) {
  const transfers = useTransfers()
  const remove = useDeleteTransfer()
  return (
    <Panel title={ACCOUNT_TEXTS.transfers}>
      <Loaded remote={transfers}>
        {(list) =>
          list.length === 0 ? (
            <p className={table.empty}>{ACCOUNT_TEXTS.noTransfers}</p>
          ) : (
            <div className={table.frame}>
              <table className={`${table.table} ${table.stacked}`}>
                <thead>
                  <tr>
                    <th scope="col">{FIELD_LABELS.date}</th>
                    <th scope="col">{FIELD_LABELS.from}</th>
                    <th scope="col">{FIELD_LABELS.to}</th>
                    <th scope="col" className={table.number}>
                      {FIELD_LABELS.amount_cents}
                    </th>
                    <th scope="col" className={table.actions}>
                      {ENTRY_TEXTS.actions}
                    </th>
                  </tr>
                </thead>
                <tbody>
                  {list.map((transfer) => {
                    const { id, date, from, to, amountCents, note } = transfer
                    const names = [accountName(accounts, from), accountName(accounts, to)] as const
                    const route = `${ACCOUNT_TEXTS.route(...names)}, ${formatDate(date)}`
                    return (
                      <tr key={id}>
                        <td className={table.date}>{formatDate(date)}</td>
                        <td data-label={FIELD_LABELS.from} className={table.words}>
                          {names[0]}
                          {note !== '' && <span className={table.detail}>{note}</span>}
                        </td>
                        <td data-label={FIELD_LABELS.to}>{names[1]}</td>
                        <td data-label={FIELD_LABELS.amount_cents} className={table.number}>
                          {formatCents(amountCents)}
                        </td>
                        <td className={table.actions}>
                          <Button
                            kind="quiet"
                            aria-label={`${FORM_TEXTS.edit} ${route}`}
                            onClick={() => onEdit(transfer)}
                          >
                            {FORM_TEXTS.edit}
                          </Button>
                          <ConfirmButton
                            kind="quiet"
                            label={FORM_TEXTS.delete}
                            accessibleLabel={`${FORM_TEXTS.delete} ${route}`}
                            title={ACCOUNT_TEXTS.deleteTransferTitle}
                            question={ACCOUNT_TEXTS.deleteTransferQuestion(...names)}
                            confirm={FORM_TEXTS.delete}
                            change={remove}
                            input={id}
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
      </Loaded>
    </Panel>
  )
}
