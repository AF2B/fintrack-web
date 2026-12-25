import { FILE_KINDS } from '../../constants/files'
import { RECEIPT_TEXTS } from '../../constants/receipts'
import { useRemoveReceipt, useSaveReceipt } from '../../hooks/useReceipt'
import type { Failure } from '../../hooks/useRemote'
import type { Transaction } from '../../hooks/useTransactions'
import { ConfirmButton } from '../shared/ConfirmButton'
import { UploadDialog } from '../shared/UploadDialog'
import styles from './ReceiptDialog.module.css'
import { ReceiptLink } from './ReceiptLink'

/** Name that the server gives to the file when it refuses it. */
const RECEIPT_FIELD = 'receipt'

/** Attaches the file that proves an entry, or removes it. */
export function ReceiptDialog({
  transaction,
  onClose,
}: {
  readonly transaction: Transaction
  readonly onClose: () => void
}) {
  const save = useSaveReceipt()
  const remove = useRemoveReceipt()
  const { id, description, hasReceipt } = transaction
  return (
    <UploadDialog
      title={RECEIPT_TEXTS.title}
      note={RECEIPT_TEXTS.note(description)}
      accept={FILE_KINDS.receipt}
      change={{
        ...save,
        failure: explain(save.failure),
        run: ([file], onDone) => file !== undefined && save.run({ id, file }, onDone),
      }}
      onDone={onClose}
      onClose={onClose}
    >
      {hasReceipt && (
        <div className={styles.current}>
          <ReceiptLink transaction={transaction} />
          <ConfirmButton
            kind="quiet"
            label={RECEIPT_TEXTS.remove}
            title={RECEIPT_TEXTS.title}
            question={RECEIPT_TEXTS.removeQuestion}
            confirm={RECEIPT_TEXTS.remove}
            change={{ ...remove, run: (input) => remove.run(input, onClose) }}
            input={id}
          />
          <p>{RECEIPT_TEXTS.replace}</p>
        </div>
      )}
    </UploadDialog>
  )
}

/** There is no marked field to look at: the file itself is what is wrong. */
function explain(failure: Failure | undefined): Failure | undefined {
  return failure?.fields.includes(RECEIPT_FIELD) === true
    ? { ...failure, message: RECEIPT_TEXTS.refused }
    : failure
}
