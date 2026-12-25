import { ENTRY_TEXTS } from '../../constants/entries'
import { type Transaction, useRestoreTransaction } from '../../hooks/useTransactions'
import { Button } from '../shared/Button'
import { FailureNote } from '../shared/FailureNote'
import styles from './UndoNote.module.css'

/** Says what was just deleted, and takes it back. */
export function UndoNote({
  deleted,
  onDone,
}: {
  readonly deleted: Transaction
  readonly onDone: () => void
}) {
  const restore = useRestoreTransaction()
  return (
    <div className={styles.note}>
      <div className={styles.row}>
        <output>{ENTRY_TEXTS.deleted(deleted.description)}</output>
        <Button disabled={restore.isRunning} onClick={() => restore.run(deleted.id, onDone)}>
          {ENTRY_TEXTS.undo}
        </Button>
      </div>
      {restore.failure !== undefined && <FailureNote failure={restore.failure} />}
    </div>
  )
}
