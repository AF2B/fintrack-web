import { useState } from 'react'

import { FILE_KINDS, FILE_TEXTS } from '../../constants/files'
import { GOAL_TEXTS } from '../../constants/goals'
import { GOALS_FILE_PATH, useImportGoals } from '../../hooks/useGoals'
import { Button } from '../shared/Button'
import { DownloadButton } from '../shared/DownloadButton'
import { PageTitle } from '../shared/PageTitle'
import { UploadDialog } from '../shared/UploadDialog'
import { GoalsPanel } from './GoalsPanel'

/** What a person saves for. */
export function GoalsPage() {
  return (
    <>
      <PageTitle actions={<Files />}>{GOAL_TEXTS.title}</PageTitle>
      <GoalsPanel />
    </>
  )
}

function Files() {
  const upload = useImportGoals()
  const [isImporting, setIsImporting] = useState(false)
  const close = () => {
    upload.reset()
    setIsImporting(false)
  }
  return (
    <>
      <Button onClick={() => setIsImporting(true)}>{FILE_TEXTS.importSheet}</Button>
      <DownloadButton
        label={FILE_TEXTS.exportSheet}
        path={GOALS_FILE_PATH}
        name={GOAL_TEXTS.fileName}
      />
      {isImporting && (
        <UploadDialog
          title={GOAL_TEXTS.importTitle}
          note={GOAL_TEXTS.importNote}
          accept={FILE_KINDS.sheet}
          change={upload}
          onDone={close}
          onClose={close}
        />
      )}
    </>
  )
}
