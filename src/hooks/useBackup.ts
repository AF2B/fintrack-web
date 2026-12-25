import { BACKUP_PATH, restoreBackup } from '../lib/api/backup'
import { useChange } from './useChange'

export { BACKUP_PATH }

/** Replaces everything with what a file has. */
export const useRestoreBackup = () => useChange(restoreBackup)
