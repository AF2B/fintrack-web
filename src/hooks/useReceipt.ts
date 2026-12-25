import { receiptUrl, removeReceipt, saveReceipt } from '../lib/api/receipts'
import { useChange } from './useChange'

export { receiptUrl }

/** Records the file that proves an entry. */
export const useSaveReceipt = () => useChange(saveReceipt)

/** Removes the file that proves an entry. */
export const useRemoveReceipt = () => useChange(removeReceipt)
