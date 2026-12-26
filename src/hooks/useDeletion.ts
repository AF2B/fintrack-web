import { useState } from 'react'

import { monthOf } from '../lib/format'
import type { Change } from './useChange'
import { useMonthChoice } from './useMonth'
import { type Transaction, useDeleteTransactions, useRestoreTransactions } from './useTransactions'

/** Deletes entries, and remembers the last ones to take them back. */
export type Deletion = {
  readonly remove: Change<readonly Transaction[]>
  /** What was just deleted, all of the same month. Empty when there is nothing. */
  readonly deleted: readonly Transaction[]
  /** Takes back what was just deleted, and shows its month. */
  readonly restore: Change<void>
}

/** Keeps a deletion. It belongs where it outlives the month: the last entry takes it away. */
export function useDeletion(): Deletion {
  const remove = useDeleteTransactions()
  const restore = useRestoreTransactions()
  const choose = useMonthChoice((state) => state.choose)
  const [deleted, setDeleted] = useState<readonly Transaction[]>([])
  return {
    deleted,
    remove: {
      ...remove,
      run: (transactions, onDone) =>
        remove.run(idsOf(transactions), () => {
          restore.reset() // what failed was about the ones before
          setDeleted(transactions)
          onDone?.()
        }),
    },
    restore: {
      ...restore,
      run: (_, onDone) =>
        restore.run(idsOf(deleted), () => {
          const [first] = deleted
          if (first !== undefined) {
            choose(monthOf(first.date))
          }
          setDeleted([])
          onDone?.()
        }),
    },
  }
}

function idsOf(transactions: readonly Transaction[]): readonly string[] {
  return transactions.map(({ id }) => id)
}
