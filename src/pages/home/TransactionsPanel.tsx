import { useDeferredValue, useState } from 'react'

import { ENTRY_TEXTS } from '../../constants/entries'
import type { Category } from '../../hooks/useCategories'
import {
  type Filter,
  NO_FILTER,
  type Transaction,
  useDeleteTransaction,
  useFilteredSheet,
} from '../../hooks/useTransactions'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'
import { EntryDialog } from './EntryDialog'
import { FilterBar } from './FilterBar'
import { TransactionTable } from './TransactionTable'
import { UndoNote } from './UndoNote'

/**
 * Entries of a month, with a filter.
 *
 * @param props.closed - a closed month can be read, not changed
 */
export function TransactionsPanel({
  month,
  closed,
  categories,
}: {
  readonly month: string
  readonly closed: boolean
  readonly categories: readonly Category[]
}) {
  const [filter, setFilter] = useState<Filter>(NO_FILTER)
  const [edited, setEdited] = useState<Transaction>()
  const [deleted, setDeleted] = useState<Transaction>()
  // Lives here because the table is gone once the last entry is.
  const remove = useDeleteTransaction()
  const removeAndTell = (transaction: Transaction, onDone?: () => void) =>
    remove.run(transaction.id, () => {
      setDeleted(transaction)
      onDone?.()
    })
  // Typing stays fast while the list follows behind.
  const sheet = useFilteredSheet(month, useDeferredValue(filter))

  return (
    <Panel title={ENTRY_TEXTS.title}>
      <FilterBar filter={filter} categories={categories} onChange={setFilter} />
      <Loaded remote={sheet}>
        {(data) =>
          data.transactions.length === 0 ? (
            <p className={table.empty}>
              {data.count === 0 ? ENTRY_TEXTS.empty : ENTRY_TEXTS.noMatch}
            </p>
          ) : (
            <TransactionTable
              transactions={data.transactions}
              count={data.count}
              categories={categories}
              closed={closed}
              remove={{ ...remove, run: removeAndTell }}
              onEdit={setEdited}
            />
          )
        }
      </Loaded>
      {deleted !== undefined && (
        <UndoNote key={deleted.id} deleted={deleted} onDone={() => setDeleted(undefined)} />
      )}
      {edited !== undefined && (
        <EntryDialog
          month={month}
          transaction={edited}
          categories={categories}
          onClose={() => setEdited(undefined)}
        />
      )}
    </Panel>
  )
}
