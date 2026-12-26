import { useState } from 'react'

import { ACCOUNT_TEXTS } from '../../constants/accounts'
import { BATCH_TEXTS, REVIEW_PAGE_SIZE } from '../../constants/batch'
import { FIELD_LABELS, FORM_TEXTS } from '../../constants/fields'
import { useAccountNames } from '../../hooks/useAccounts'
import { type ReviewedEntry, useCreateBatch } from '../../hooks/useBatch'
import type { Category } from '../../hooks/useCategories'
import { useRequestKey } from '../../hooks/useChange'
import { useMonthChoice } from '../../hooks/useMonth'
import { monthOf } from '../../lib/format'
import { selectableAccounts } from '../shared/accountName'
import { Button } from '../shared/Button'
import { Dialog } from '../shared/Dialog'
import { FailureNote } from '../shared/FailureNote'
import table from '../shared/Table.module.css'
import styles from './ReviewDialog.module.css'
import { ReviewRow } from './ReviewRow'
import { isSameName, UnknownAccounts } from './UnknownAccounts'

/** Choice that leaves each entry in the account that the file names. */
const FROM_FILE = 'file'

/** Entry of a file, and whether to record it. */
export type Line = { readonly entry: ReviewedEntry; readonly isChosen: boolean }

/**
 * Lists the entries of a file before they are recorded. What the person seems to
 * have already starts out.
 */
export function ReviewDialog({
  entries,
  categories,
  onClose,
}: {
  readonly entries: readonly ReviewedEntry[]
  readonly categories: readonly Category[]
  readonly onClose: () => void
}) {
  const everyAccount = useAccountNames()
  const accounts = selectableAccounts(everyAccount)
  const key = useRequestKey()
  const save = useCreateBatch()
  const showMonth = useMonthChoice((state) => state.choose)
  const [shown, setShown] = useState(REVIEW_PAGE_SIZE)
  const [lines, setLines] = useState<readonly Line[]>(() =>
    entries.map((entry) => ({ entry, isChosen: !entry.closed && entry.repeats === undefined })),
  )
  const namesAccounts = lines.some(({ entry }) => entry.account !== '')
  const [account, setAccount] = useState(namesAccounts ? FROM_FILE : '')
  const chosen = lines
    .filter(({ isChosen }) => isChosen)
    .map(({ entry }) => inAccount(entry, account))
  const open = lines.filter(({ entry }) => !entry.closed)
  const hidden = lines.length - shown

  const choose = (changed: number, isChosen: boolean) =>
    setLines(lines.map((line, index) => (index === changed ? { ...line, isChosen } : line)))
  const chooseAll = (isChosen: boolean) =>
    setLines(lines.map((line) => ({ ...line, isChosen: isChosen && !line.entry.closed })))
  const setCategory = ({ description, direction }: ReviewedEntry, category: string) =>
    setLines(
      lines.map((line) =>
        line.entry.description === description && line.entry.direction === direction
          ? { ...line, entry: { ...line.entry, category } }
          : line,
      ),
    )
  const putIn = (name: string, id: string) => {
    setLines((current) => current.map((line) => ({ ...line, entry: known(line.entry, name, id) })))
    setAccount(FROM_FILE)
  }
  const finish = () => {
    const last = chosen.at(-1) // the server sorts them by day
    if (last !== undefined) {
      showMonth(monthOf(last.date))
    }
    onClose()
  }

  return (
    <Dialog title={BATCH_TEXTS.reviewTitle} size="wide" onClose={onClose}>
      <Notes entries={entries} />
      <UnknownAccounts entries={lines.map(({ entry }) => entry)} onCreate={putIn} />
      {(accounts.length > 0 || namesAccounts) && (
        <label className={styles.account}>
          {ACCOUNT_TEXTS.ofStatement}
          <select
            className={`${styles.category} ${styles.wide}`}
            value={account}
            onChange={(event) => setAccount(event.target.value)}
          >
            {namesAccounts && <option value={FROM_FILE}>{ACCOUNT_TEXTS.fromFile}</option>}
            <option value="">{ACCOUNT_TEXTS.none}</option>
            {accounts.map(({ id, name }) => (
              <option key={id} value={id}>
                {name}
              </option>
            ))}
          </select>
        </label>
      )}
      <div className={`${table.frame} ${styles.lines}`}>
        <table className={table.table}>
          <thead>
            <tr>
              <th scope="col">
                <input
                  type="checkbox"
                  className={table.check}
                  aria-label={BATCH_TEXTS.all}
                  checked={open.length > 0 && chosen.length === open.length}
                  disabled={open.length === 0}
                  onChange={(event) => chooseAll(event.target.checked)}
                />
              </th>
              <th scope="col">{FIELD_LABELS.date}</th>
              <th scope="col">{FIELD_LABELS.description}</th>
              <th scope="col">{FIELD_LABELS.category}</th>
              <th scope="col" className={table.number}>
                {FIELD_LABELS.amount_cents}
              </th>
            </tr>
          </thead>
          <tbody>
            {lines.slice(0, shown).map((line, index) => (
              <ReviewRow
                // oxlint-disable-next-line react/no-array-index-key -- the lines never move
                key={index}
                line={{ ...line, entry: inAccount(line.entry, account) }}
                accounts={everyAccount}
                categories={categories}
                onChoose={(isChosen) => choose(index, isChosen)}
                onCategory={(category) => setCategory(line.entry, category)}
              />
            ))}
          </tbody>
        </table>
        {hidden > 0 && (
          <div className={styles.more}>
            <Button kind="quiet" onClick={() => setShown(shown + REVIEW_PAGE_SIZE)}>
              {BATCH_TEXTS.more(Math.min(hidden, REVIEW_PAGE_SIZE))}
            </Button>
          </div>
        )}
      </div>
      <p className={styles.count}>{BATCH_TEXTS.count(chosen.length, lines.length)}</p>
      {save.failure !== undefined && <FailureNote failure={save.failure} />}
      <div className={styles.buttons}>
        <Button onClick={onClose}>{FORM_TEXTS.cancel}</Button>
        <Button
          kind="primary"
          disabled={chosen.length === 0 || save.isRunning}
          onClick={() => save.run({ key, entries: chosen }, finish)}
        >
          {save.isRunning ? FORM_TEXTS.saving : BATCH_TEXTS.save(chosen.length)}
        </Button>
      </div>
    </Dialog>
  )
}

/** Says why some lines start out, before a person looks for them. */
function Notes({ entries }: { readonly entries: readonly ReviewedEntry[] }) {
  const closed = entries.filter((entry) => entry.closed).length
  const repeated = entries.filter((entry) => !entry.closed && entry.repeats !== undefined).length
  return (
    <div className={styles.notes}>
      {repeated > 0 && <p>{BATCH_TEXTS.repeated(repeated)}</p>}
      {closed > 0 && <p>{BATCH_TEXTS.closed(closed)}</p>}
      <p>{BATCH_TEXTS.reviewNote}</p>
    </div>
  )
}

/** Puts an entry in the account that was just created, when the file names it. */
function known(entry: ReviewedEntry, name: string, id: string): ReviewedEntry {
  const { unknownAccount } = entry
  return unknownAccount !== undefined && isSameName(unknownAccount.name, name)
    ? { ...entry, account: id, note: unknownAccount.note, unknownAccount: undefined }
    : entry
}

/** Puts an entry in the account chosen for the whole file. */
function inAccount(entry: ReviewedEntry, account: string): ReviewedEntry {
  return account === FROM_FILE ? entry : { ...entry, account }
}
