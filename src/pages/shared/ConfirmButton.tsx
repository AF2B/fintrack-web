import { useState } from 'react'

import { FORM_TEXTS } from '../../constants/fields'
import type { Change } from '../../hooks/useChange'
import { Button, type ButtonKind } from './Button'
import styles from './ConfirmButton.module.css'
import { Dialog } from './Dialog'
import { FailureNote } from './FailureNote'

/**
 * Button of a change that asks before it happens.
 *
 * @param props.change - what happens once a person confirms
 * @param props.input - what the change is about
 * @param props.question - what is about to happen, and whether it can be undone
 * @param props.confirm - text of the button that goes ahead
 */
export function ConfirmButton<Input, Output>({
  label,
  accessibleLabel = label,
  kind = 'secondary',
  title,
  question,
  confirm,
  change,
  input,
}: {
  readonly label: string
  readonly accessibleLabel?: string
  readonly kind?: ButtonKind
  readonly title: string
  readonly question: string
  readonly confirm: string
  readonly change: Change<Input, Output>
  readonly input: Input
}) {
  const [isOpen, setIsOpen] = useState(false)
  const close = () => {
    change.reset()
    setIsOpen(false)
  }
  return (
    <>
      <Button kind={kind} aria-label={accessibleLabel} onClick={() => setIsOpen(true)}>
        {label}
      </Button>
      {isOpen && (
        <Dialog title={title} onClose={close}>
          <p className={styles.question}>{question}</p>
          {change.failure !== undefined && <FailureNote failure={change.failure} />}
          <div className={styles.buttons}>
            <Button onClick={close}>{FORM_TEXTS.cancel}</Button>
            <Button
              kind="danger"
              disabled={change.isRunning}
              onClick={() => change.run(input, close)}
            >
              {confirm}
            </Button>
          </div>
        </Dialog>
      )}
    </>
  )
}
