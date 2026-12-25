import {
  type Archive,
  type ArchiveOrigin,
  clearHistory,
  closeMonth,
  deleteArchive,
  fetchHistory,
  type History,
  HISTORY_FILE_PATH,
  importArchives,
  monthFilePath,
  type MonthHistory,
  reopenMonth,
  type YearHistory,
} from '../lib/api/history'
import { useChange } from './useChange'
import { type Remote, useRemote } from './useRemote'

export { HISTORY_FILE_PATH, monthFilePath }
export type { Archive, ArchiveOrigin, History, MonthHistory, YearHistory }

/** Loads everything that was archived. */
export function useHistory(): Remote<History> {
  return useRemote(['history'], fetchHistory)
}

/** Archives files. */
export const useImportArchives = () => useChange(importArchives)

/** Deletes an imported file, with its entries. */
export const useDeleteArchive = () => useChange(deleteArchive)

/** Deletes the whole history. */
export const useClearHistory = () => useChange(clearHistory)

/** Closes a month. */
export const useCloseMonth = () => useChange(closeMonth)

/** Opens a closed month again. */
export const useReopenMonth = () => useChange(reopenMonth)
