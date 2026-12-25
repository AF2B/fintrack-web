import { FILE_TEXTS } from '../../constants/files'
import { HISTORY_TEXTS } from '../../constants/history'
import { monthFilePath, useCloseMonth, useReopenMonth } from '../../hooks/useHistory'
import { monthReportPath } from '../../hooks/useReports'
import type { Sheet } from '../../hooks/useTransactions'
import { formatMonth } from '../../lib/format'
import { ConfirmButton } from '../shared/ConfirmButton'
import { DownloadButton } from '../shared/DownloadButton'
import styles from './MonthActions.module.css'

/** What a person does with a whole month. An empty one has nothing to do. */
export function MonthActions({ sheet }: { readonly sheet: Sheet }) {
  const close = useCloseMonth()
  const reopen = useReopenMonth()
  if (sheet.count === 0) {
    return null
  }
  const month = formatMonth(sheet.month)
  return (
    <div className={styles.actions}>
      {sheet.closed ? (
        <ConfirmButton
          label={HISTORY_TEXTS.reopen}
          title={HISTORY_TEXTS.reopen}
          question={HISTORY_TEXTS.reopenQuestion(month)}
          confirm={HISTORY_TEXTS.reopen}
          change={reopen}
          input={sheet.month}
        />
      ) : (
        <ConfirmButton
          label={HISTORY_TEXTS.close}
          title={HISTORY_TEXTS.close}
          question={HISTORY_TEXTS.closeQuestion(month)}
          confirm={HISTORY_TEXTS.close}
          change={close}
          input={sheet.month}
        />
      )}
      <DownloadButton
        label={FILE_TEXTS.exportSheet}
        path={monthFilePath(sheet.month)}
        name={HISTORY_TEXTS.monthFileName(sheet.month)}
      />
      <DownloadButton
        label={FILE_TEXTS.report}
        path={monthReportPath(sheet.month)}
        name={HISTORY_TEXTS.monthReportName(sheet.month)}
      />
    </div>
  )
}
