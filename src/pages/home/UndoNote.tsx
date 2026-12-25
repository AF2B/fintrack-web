import { ENTRY_TEXTS } from '../../constants/entries'
import { type Transaction, useRestoreTransactions } from '../../hooks/useTransactions'
import { Button } from '../shared/Button'
import { FailureNote } from '../shared/FailureNote'
import styles from './UndoNote.module.css'

/**
 * Says what was just deleted, and takes it back.
 *
 * @param props.deleted - at least one entry
 */
export function UndoNote({
  deleted,
  onDone,
}: {
  readonly deleted: readonly Transaction[]
  readonly onDone: () => void
}) {
  const restore = useRestoreTransactions()
  const [first] = deleted
  return (
    <div className={styles.note}>
      <div className={styles.row}>
        <output>
          {deleted.length === 1 && first !== undefined
            ? ENTRY_TEXTS.deleted(first.description)
            : ENTRY_TEXTS.deletedMany(deleted.length)}
        </output>
        <Button
          disabled={restore.isRunning}
          onClick={() =>
            restore.run(
              deleted.map(({ id }) => id),
              onDone,
            )
          }
        >
          {ENTRY_TEXTS.undo}
        </Button>
      </div>
      {restore.failure !== undefined && <FailureNote failure={restore.failure} />}
    </div>
  )
}
