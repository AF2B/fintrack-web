import { ENTRY_TEXTS } from '../../constants/entries'
import type { Deletion } from '../../hooks/useDeletion'
import { Button } from '../shared/Button'
import { FailureNote } from '../shared/FailureNote'
import styles from './UndoNote.module.css'

/**
 * Says what was just deleted, and takes it back.
 *
 * @param props.deletion - with at least one deleted entry
 */
export function UndoNote({ deletion: { deleted, restore } }: { readonly deletion: Deletion }) {
  const [first] = deleted
  return (
    <div className={styles.note}>
      <div className={styles.row}>
        <output>
          {deleted.length === 1 && first !== undefined
            ? ENTRY_TEXTS.deleted(first.description)
            : ENTRY_TEXTS.deletedMany(deleted.length)}
        </output>
        <Button disabled={restore.isRunning} onClick={() => restore.run()}>
          {ENTRY_TEXTS.undo}
        </Button>
      </div>
      {restore.failure !== undefined && <FailureNote failure={restore.failure} />}
    </div>
  )
}
