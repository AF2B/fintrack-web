import { useState } from 'react'

import { FILE_KINDS, FILE_TEXTS } from '../../constants/files'
import { HISTORY_TEXTS } from '../../constants/history'
import { HOME_TEXTS } from '../../constants/home'
import { type Category, useCategories } from '../../hooks/useCategories'
import {
  type History,
  HISTORY_FILE_PATH,
  useHistory,
  useImportArchives,
} from '../../hooks/useHistory'
import { HISTORY_REPORT_PATH } from '../../hooks/useReports'
import { formatCents } from '../../lib/format'
import { Bars } from '../shared/Bars'
import { Button } from '../shared/Button'
import { DownloadButton } from '../shared/DownloadButton'
import { Figures } from '../shared/Figures'
import { Loaded } from '../shared/Loaded'
import { PageTitle } from '../shared/PageTitle'
import { Panel } from '../shared/Panel'
import { spendingBars } from '../shared/spendingBars'
import table from '../shared/Table.module.css'
import { UploadDialog } from '../shared/UploadDialog'
import { ArchivesPanel } from './ArchivesPanel'
import { MonthsPanel } from './MonthsPanel'
import { SpendingByMonthPanel } from './SpendingByMonthPanel'
import { YearsPanel } from './YearsPanel'

/** Closed months and imported files, side by side. */
export function HistoryPage() {
  const history = useHistory()
  const categories = useCategories()
  return (
    <>
      <PageTitle actions={<Files />}>{HISTORY_TEXTS.title}</PageTitle>
      <Loaded remote={categories}>
        {(list) => (
          <Loaded remote={history}>
            {(data) => <Comparison history={data} categories={list} />}
          </Loaded>
        )}
      </Loaded>
    </>
  )
}

function Files() {
  const upload = useImportArchives()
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
        path={HISTORY_FILE_PATH}
        name={HISTORY_TEXTS.fileName}
      />
      <DownloadButton
        label={FILE_TEXTS.report}
        path={HISTORY_REPORT_PATH}
        name={HISTORY_TEXTS.reportName}
      />
      {isImporting && (
        <UploadDialog
          title={HISTORY_TEXTS.importTitle}
          note={HISTORY_TEXTS.importNote}
          accept={FILE_KINDS.statement}
          multiple
          change={upload}
          onDone={close}
          onClose={close}
        />
      )}
    </>
  )
}

function Comparison({
  history,
  categories,
}: {
  readonly history: History
  readonly categories: readonly Category[]
}) {
  if (history.archives.length === 0) {
    return <p className={table.empty}>{HISTORY_TEXTS.empty}</p>
  }
  return (
    <>
      <Figures
        label={HISTORY_TEXTS.totals}
        figures={[
          { label: HOME_TEXTS.balance, value: formatCents(history.summary.balanceCents) },
          { label: HOME_TEXTS.income, value: formatCents(history.summary.incomeCents) },
          { label: HOME_TEXTS.expense, value: formatCents(history.summary.expenseCents) },
          { label: HISTORY_TEXTS.entries, value: String(history.count) },
        ]}
      />
      <MonthsPanel months={history.months} />
      {history.years.length > 1 && <YearsPanel years={history.years} />}
      {history.spending.length > 0 && (
        <>
          <Panel title={HISTORY_TEXTS.spending}>
            <Bars bars={spendingBars(history.spending, categories)} />
          </Panel>
          <SpendingByMonthPanel history={history} categories={categories} />
        </>
      )}
      <ArchivesPanel archives={history.archives} />
    </>
  )
}
