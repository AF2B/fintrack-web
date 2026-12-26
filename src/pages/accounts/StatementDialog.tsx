import { ACCOUNT_TEXTS } from '../../constants/accounts'
import { FORM_TEXTS } from '../../constants/fields'
import type { Account, Statement } from '../../hooks/useAccounts'
import { useCategories } from '../../hooks/useCategories'
import { useStatementEntries } from '../../hooks/useTransactions'
import { formatDate } from '../../lib/format'
import { Button } from '../shared/Button'
import { Dialog } from '../shared/Dialog'
import { FoundEntries } from '../shared/FoundEntries'
import { Loaded } from '../shared/Loaded'
import styles from './StatementDialog.module.css'

/** Lists what is in a statement of a credit card. */
export function StatementDialog({
  card,
  statement,
  onClose,
}: {
  readonly card: Account
  readonly statement: Statement
  readonly onClose: () => void
}) {
  const entries = useStatementEntries(card.id, statement.closesOn)
  const categories = useCategories()
  const title = ACCOUNT_TEXTS.entriesOf(formatDate(statement.dueOn))
  return (
    <Dialog title={title} size="wide" onClose={onClose}>
      <Loaded remote={categories}>
        {(list) => (
          <Loaded remote={entries}>
            {(found) => <FoundEntries label={title} found={found} categories={list} />}
          </Loaded>
        )}
      </Loaded>
      <div className={styles.buttons}>
        <Button onClick={onClose}>{FORM_TEXTS.close}</Button>
      </div>
    </Dialog>
  )
}
