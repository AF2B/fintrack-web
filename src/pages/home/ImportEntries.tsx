import { useState } from 'react'

import { BATCH_TEXTS } from '../../constants/batch'
import { FILE_KINDS } from '../../constants/files'
import { type ReviewedEntry, useReviewFiles } from '../../hooks/useBatch'
import type { Category } from '../../hooks/useCategories'
import { UploadDialog } from '../shared/UploadDialog'
import { ReviewDialog } from './ReviewDialog'

/** Chooses files, and then which of their entries to record. */
export function ImportEntries({
  categories,
  onClose,
}: {
  readonly categories: readonly Category[]
  readonly onClose: () => void
}) {
  const review = useReviewFiles()
  const [entries, setEntries] = useState<readonly ReviewedEntry[]>()
  return entries === undefined ? (
    <UploadDialog
      title={BATCH_TEXTS.title}
      note={BATCH_TEXTS.note}
      accept={FILE_KINDS.statement}
      confirm={BATCH_TEXTS.review}
      multiple
      change={review}
      onDone={setEntries}
      onClose={onClose}
    />
  ) : (
    <ReviewDialog entries={entries} categories={categories} onClose={onClose} />
  )
}
