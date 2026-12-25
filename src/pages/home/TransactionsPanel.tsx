import { useDeferredValue, useState } from 'react'

import { ENTRY_TEXTS } from '../../constants/entries'
import type { Category } from '../../hooks/useCategories'
import {
  type Filter,
  NO_FILTER,
  type Transaction,
  useDeleteTransactions,
  useFilteredSheet,
  useMoveTransactions,
} from '../../hooks/useTransactions'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'
import { EntryDialog } from './EntryDialog'
import { FilterBar } from './FilterBar'
import { type CategoryChange, SelectionBar } from './SelectionBar'
import { TagBar } from './TagBar'
import { TransactionTable } from './TransactionTable'
import { UndoNote } from './UndoNote'

/** Selection without any entry. */
const NOTHING: ReadonlySet<string> = new Set()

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
  const [deleted, setDeleted] = useState<readonly Transaction[]>([])
  const [selected, setSelected] = useState<ReadonlySet<string>>(NOTHING)
  // Both live here because the table is gone once the last entry is.
  const move = useMoveTransactions()
  const moveAndUnmark = (change: CategoryChange) => move.run(change, () => setSelected(NOTHING))
  const remove = useDeleteTransactions()
  const removeAndTell = (transactions: readonly Transaction[], onDone?: () => void) =>
    remove.run(
      transactions.map(({ id }) => id),
      () => {
        setDeleted(transactions)
        setSelected(NOTHING)
        onDone?.()
      },
    )
  // Typing stays fast while the list follows behind.
  const sheet = useFilteredSheet(month, useDeferredValue(filter))
  // Only what the person sees: a filter hides the other marked ones.
  const chosen =
    sheet.status === 'success' ? sheet.data.transactions.filter(({ id }) => selected.has(id)) : []

  return (
    <Panel title={ENTRY_TEXTS.title}>
      <FilterBar filter={filter} categories={categories} onChange={setFilter} />
      {sheet.status === 'success' && (
        <TagBar
          tags={sheet.data.tags}
          chosen={filter.tag}
          onChoose={(tag) => setFilter({ ...filter, tag })}
        />
      )}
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
              selected={selected}
              onSelect={setSelected}
              remove={{ ...remove, run: removeAndTell }}
              onEdit={setEdited}
            />
          )
        }
      </Loaded>
      {selected.size > 0 && !closed && (
        <SelectionBar
          chosen={chosen}
          categories={categories}
          move={{ ...move, run: moveAndUnmark }}
          remove={{ ...remove, run: removeAndTell }}
          onClear={() => setSelected(NOTHING)}
        />
      )}
      {selected.size === 0 && deleted.length > 0 && (
        <UndoNote key={deleted[0]?.id} deleted={deleted} onDone={() => setDeleted([])} />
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
