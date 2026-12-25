import { type ReactNode, useId, useState } from 'react'

import { FORM_TEXTS } from '../../constants/fields'
import { FILE_TEXTS } from '../../constants/files'
import type { Change } from '../../hooks/useChange'
import { Button } from './Button'
import { Dialog } from './Dialog'
import { FailureNote } from './FailureNote'
import styles from './UploadDialog.module.css'

/**
 * Sends files, and lists what must be fixed in them.
 *
 * @param props.note - what happens to the data that is already there
 * @param props.accept - kinds of file
 * @param props.confirm - text of the button that goes ahead
 * @param props.multiple - accepts more than one file
 * @param props.children - what is there now, before the field
 * @param props.change - what receives the files
 * @param props.onDone - called when the server accepts them
 */
export function UploadDialog<Output>({
  title,
  note,
  accept,
  confirm = FILE_TEXTS.send,
  multiple = false,
  children,
  change,
  onDone,
  onClose,
}: {
  readonly title: string
  readonly note: string
  readonly accept: string
  readonly confirm?: string
  readonly multiple?: boolean
  readonly children?: ReactNode
  readonly change: Change<readonly File[], Output>
  readonly onDone: (output: Output) => void
  readonly onClose: () => void
}) {
  const id = useId()
  const [files, setFiles] = useState<readonly File[]>([])
  return (
    <Dialog title={title} onClose={onClose}>
      <p className={styles.note}>{note}</p>
      {children}
      <label htmlFor={id} className={styles.label}>
        {FILE_TEXTS.file}
      </label>
      <input
        id={id}
        type="file"
        accept={accept}
        multiple={multiple}
        className={styles.input}
        onClick={(event) => {
          // The same file, now corrected, only counts as a change after an empty field.
          event.currentTarget.value = ''
          setFiles([])
        }}
        onChange={(event) => {
          change.reset()
          setFiles([...(event.target.files ?? [])])
        }}
      />
      {change.failure !== undefined && <FailureNote failure={change.failure} />}
      <div className={styles.buttons}>
        <Button onClick={onClose}>{FORM_TEXTS.cancel}</Button>
        <Button
          kind="primary"
          disabled={files.length === 0 || change.isRunning}
          onClick={() => change.run(files, onDone)}
        >
          {change.isRunning ? FILE_TEXTS.sending : confirm}
        </Button>
      </div>
    </Dialog>
  )
}
