import { shrinkPicture } from '../shrinkPicture'
import { sendJson } from './client'

/** Address of the file that proves an entry, for the browser to open. */
export function receiptUrl(id: string): string {
  return `/api${receiptPath(id)}`
}

/** Records the file that proves an entry, in place of any other. */
export async function saveReceipt(change: {
  readonly id: string
  readonly file: File
}): Promise<void> {
  await sendJson('PUT', receiptPath(change.id), await shrinkPicture(change.file))
}

/** Removes the file that proves an entry. */
export async function removeReceipt(id: string): Promise<void> {
  await sendJson('DELETE', receiptPath(id))
}

function receiptPath(id: string): string {
  return `/transactions/${id}/receipt`
}
