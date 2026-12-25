import { sendJson } from './client'
import { record, whole } from './decode'

/** Address of the file with everything that a person has. */
export const BACKUP_PATH = '/backup'

/**
 * Replaces everything with what a file has: all of it, or none.
 *
 * @returns how many unfinished entries of an old backup were left out
 */
export async function restoreBackup(files: readonly File[]): Promise<number> {
  const answer = await sendJson('PUT', BACKUP_PATH, files[0])
  return whole(record(answer, 'restored'), 'skipped_drafts')
}
