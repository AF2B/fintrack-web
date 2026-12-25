import { ENTRY_TEXTS } from '../../constants/entries'
import { HISTORY_TEXTS, ORIGIN_LABELS } from '../../constants/history'
import { HOME_TEXTS } from '../../constants/home'
import { type Archive, useClearHistory, useDeleteArchive } from '../../hooks/useHistory'
import { formatCents, formatDate, formatMonth } from '../../lib/format'
import { ConfirmButton } from '../shared/ConfirmButton'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'

/** Everything in the history, one per line. */
export function ArchivesPanel({ archives }: { readonly archives: readonly Archive[] }) {
  const clear = useClearHistory()
  return (
    <Panel
      title={HISTORY_TEXTS.archives}
      actions={
        <ConfirmButton
          kind="danger"
          label={HISTORY_TEXTS.clear}
          title={HISTORY_TEXTS.clear}
          question={HISTORY_TEXTS.clearQuestion}
          confirm={HISTORY_TEXTS.clearConfirm}
          change={clear}
          input={undefined}
        />
      }
    >
      <div className={table.frame}>
        <table className={table.table}>
          <thead>
            <tr>
              <th scope="col">{HISTORY_TEXTS.period}</th>
              <th scope="col">{HISTORY_TEXTS.registeredOn}</th>
              <th scope="col" className={table.number}>
                {HISTORY_TEXTS.entries}
              </th>
              <th scope="col" className={table.number}>
                {HOME_TEXTS.income}
              </th>
              <th scope="col" className={table.number}>
                {HOME_TEXTS.expense}
              </th>
              <th scope="col" className={table.number}>
                {HOME_TEXTS.balance}
              </th>
              <th scope="col" className={table.actions}>
                {ENTRY_TEXTS.actions}
              </th>
            </tr>
          </thead>
          <tbody>
            {archives.map((archive) => (
              <ArchiveRow key={archive.id} archive={archive} />
            ))}
          </tbody>
        </table>
      </div>
    </Panel>
  )
}

function ArchiveRow({ archive }: { readonly archive: Archive }) {
  const { id, name, origin, month, registeredOn, summary, count } = archive
  const remove = useDeleteArchive()
  return (
    <tr>
      <td>
        {month === undefined ? name : formatMonth(month)}
        <span className={table.detail}>{ORIGIN_LABELS[origin]}</span>
      </td>
      <td className={table.date}>{formatDate(registeredOn)}</td>
      <td className={table.number}>{count}</td>
      <td className={table.number}>{formatCents(summary.incomeCents)}</td>
      <td className={table.number}>{formatCents(summary.expenseCents)}</td>
      <td className={table.number}>{formatCents(summary.balanceCents)}</td>
      <td className={table.actions}>
        {origin === 'importacao' && (
          <ConfirmButton
            kind="quiet"
            label={HISTORY_TEXTS.remove}
            accessibleLabel={`${HISTORY_TEXTS.remove} ${name}`}
            title={HISTORY_TEXTS.deleteTitle}
            question={HISTORY_TEXTS.deleteQuestion(name)}
            confirm={HISTORY_TEXTS.remove}
            change={remove}
            input={id}
          />
        )}
      </td>
    </tr>
  )
}
