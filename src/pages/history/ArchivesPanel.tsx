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
        <table className={`${table.table} ${table.stacked}`}>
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
      <td className={table.words}>
        {month === undefined ? name : formatMonth(month)}
        <span className={table.detail}>{ORIGIN_LABELS[origin]}</span>
      </td>
      <td data-label={HISTORY_TEXTS.registeredOn} className={table.date}>
        {formatDate(registeredOn)}
      </td>
      <td data-label={HISTORY_TEXTS.entries} className={table.number}>
        {count}
      </td>
      <td data-label={HOME_TEXTS.income} className={table.number}>
        {formatCents(summary.incomeCents)}
      </td>
      <td data-label={HOME_TEXTS.expense} className={table.number}>
        {formatCents(summary.expenseCents)}
      </td>
      <td data-label={HOME_TEXTS.balance} className={table.number}>
        {formatCents(summary.balanceCents)}
      </td>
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
