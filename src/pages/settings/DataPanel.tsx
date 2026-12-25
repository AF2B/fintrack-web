import { type ReactNode, useState } from 'react'

import { FILE_KINDS } from '../../constants/files'
import { SETTINGS_TEXTS } from '../../constants/settings'
import { BACKUP_PATH, useRestoreBackup } from '../../hooks/useBackup'
import { useSession } from '../../hooks/useSession'
import { useClearTransactions } from '../../hooks/useTransactions'
import { Button } from '../shared/Button'
import { ConfirmButton } from '../shared/ConfirmButton'
import { DownloadButton } from '../shared/DownloadButton'
import { Panel } from '../shared/Panel'
import { UploadDialog } from '../shared/UploadDialog'
import styles from './DataPanel.module.css'

/** What a person does with the data as a whole. */
export function DataPanel() {
  const clear = useClearTransactions()
  const session = useSession()
  const isShared = session.status === 'success' && session.data.shared
  return (
    <Panel title={SETTINGS_TEXTS.data}>
      {isShared && <p>{SETTINGS_TEXTS.familyNote}</p>}
      <Line note={SETTINGS_TEXTS.backupNote}>
        <DownloadButton
          label={SETTINGS_TEXTS.backup}
          path={BACKUP_PATH}
          name={SETTINGS_TEXTS.backupName}
        />
      </Line>
      <Restore />
      <Line note={SETTINGS_TEXTS.clearNote}>
        <ConfirmButton
          kind="danger"
          label={SETTINGS_TEXTS.clear}
          title={SETTINGS_TEXTS.clear}
          question={SETTINGS_TEXTS.clearQuestion}
          confirm={SETTINGS_TEXTS.clearConfirm}
          change={clear}
          input={undefined}
        />
      </Line>
    </Panel>
  )
}

function Restore() {
  const restore = useRestoreBackup()
  const [isOpen, setIsOpen] = useState(false)
  const [skipped, setSkipped] = useState<number>()
  const close = () => {
    restore.reset()
    setIsOpen(false)
  }
  return (
    <>
      <Line note={SETTINGS_TEXTS.restoreNote}>
        <output>{skipped !== undefined && SETTINGS_TEXTS.restored(skipped)}</output>
        <Button kind="danger" onClick={() => setIsOpen(true)}>
          {SETTINGS_TEXTS.restore}
        </Button>
      </Line>
      {isOpen && (
        <UploadDialog
          title={SETTINGS_TEXTS.restore}
          note={SETTINGS_TEXTS.restoreNote}
          accept={FILE_KINDS.backup}
          confirm={SETTINGS_TEXTS.restoreConfirm}
          change={restore}
          onDone={(count) => {
            setSkipped(count)
            close()
          }}
          onClose={close}
        />
      )}
    </>
  )
}

function Line({ note, children }: { readonly note: string; readonly children: ReactNode }) {
  return (
    <div className={styles.line}>
      <p>{note}</p>
      {children}
    </div>
  )
}
