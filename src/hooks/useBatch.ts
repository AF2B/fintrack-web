import { createBatch, type ReviewedEntry, reviewFiles } from '../lib/api/batch'
import { useChange } from './useChange'

export type { ReviewedEntry }

/** Reads files, to be reviewed before anything is recorded. */
export const useReviewFiles = () => useChange(reviewFiles)

/** Records many entries at once. */
export const useCreateBatch = () => useChange(createBatch)
