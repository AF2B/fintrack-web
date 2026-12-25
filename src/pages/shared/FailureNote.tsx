import { REMOTE_TEXTS } from '../../constants/remote'
import type { Failure } from '../../hooks/useRemote'
import { Button } from './Button'
import styles from './FailureNote.module.css'

/**
 * Says what went wrong, and how to go on.
 *
 * @param props.retry - tries again, when that may help
 */
export function FailureNote({
  failure,
  retry,
}: {
  readonly failure: Failure
  readonly retry?: () => void
}) {
  return (
    <div role="alert" className={styles.note}>
      <p>{failure.message}</p>
      {failure.requestId !== undefined && (
        <p className={styles.requestId}>
          {REMOTE_TEXTS.requestId} {failure.requestId}
        </p>
      )}
      {retry !== undefined && <Button onClick={retry}>{REMOTE_TEXTS.retry}</Button>}
    </div>
  )
}
