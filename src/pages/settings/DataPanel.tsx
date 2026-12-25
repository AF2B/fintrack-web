import { SETTINGS_TEXTS } from '../../constants/settings'
import { useClearTransactions } from '../../hooks/useTransactions'
import { ConfirmButton } from '../shared/ConfirmButton'
import { Panel } from '../shared/Panel'
import styles from './DataPanel.module.css'

/** What a person does with the data as a whole. */
export function DataPanel() {
  const clear = useClearTransactions()
  return (
    <Panel title={SETTINGS_TEXTS.data}>
      <div className={styles.line}>
        <p>{SETTINGS_TEXTS.clearNote}</p>
        <ConfirmButton
          kind="danger"
          label={SETTINGS_TEXTS.clear}
          title={SETTINGS_TEXTS.clear}
          question={SETTINGS_TEXTS.clearQuestion}
          confirm={SETTINGS_TEXTS.clearConfirm}
          change={clear}
          input={undefined}
        />
      </div>
    </Panel>
  )
}
