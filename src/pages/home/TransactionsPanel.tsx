import { useDeferredValue, useState } from 'react'

import { ENTRY_TEXTS } from '../../constants/entries'
import type { Category } from '../../hooks/useCategories'
import type { Deletion } from '../../hooks/useDeletion'
import { useOrder } from '../../hooks/useOrder'
import {
  type Filter,
  type Transaction,
  useAssignTransactions,
  useFilteredSheet,
  useMoveTransactions,
} from '../../hooks/useTransactions'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'
import { EntryDialog } from './EntryDialog'
import { FilterBar } from './FilterBar'
import { ReceiptDialog } from './ReceiptDialog'
import { SearchDialog } from './SearchDialog'
import { type Destination, SelectionBar } from './SelectionBar'
import { TagBar } from './TagBar'
import { TransactionTable } from './TransactionTable'
import { UndoNote } from './UndoNote'

/** Selection without any entry. */
const NOTHING: ReadonlySet<string> = new Set()

/**
 * Entries of a month, with a filter.
 *
 * @param props.closed - a closed month can be read, not changed
 * @param props.deletion - deletes entries of the month, and takes back the last ones
 */
export function TransactionsPanel({
  month,
  closed,
  categories,
  filter,
  onFilter: setFilter,
  deletion,
}: {
  readonly month: string
  readonly closed: boolean
  readonly categories: readonly Category[]
  readonly filter: Filter
  readonly onFilter: (filter: Filter) => void
  readonly deletion: Deletion
}) {
  const { order, choose: chooseOrder, apply: inOrder } = useOrder()
  const [isSearching, setIsSearching] = useState(false)
  const [edited, setEdited] = useState<Transaction>()
  const [selected, setSelected] = useState<ReadonlySet<string>>(NOTHING)
  const [proved, setProved] = useState<Transaction>()
  // They live here because the table is gone once the last entry is.
  const move = useMoveTransactions()
  const assign = useAssignTransactions()
  const unmark = () => setSelected(NOTHING)
  // What failed was about the entries that were marked before.
  const mark = (ids: ReadonlySet<string>) => {
    if (move.failure !== undefined || assign.failure !== undefined) {
      move.reset()
      assign.reset()
    }
    setSelected(ids)
  }
  const remove = {
    ...deletion.remove,
    run: (transactions: readonly Transaction[], onDone?: () => void) =>
      deletion.remove.run(transactions, () => {
        unmark()
        onDone?.()
      }),
  }
  // Typing stays fast while the list follows behind.
  const sheet = useFilteredSheet(month, useDeferredValue(filter))
  // Only what the person sees: a filter hides the other marked ones.
  const chosen =
    sheet.status === 'success' ? sheet.data.transactions.filter(({ id }) => selected.has(id)) : []
  const moveAndUnmark = (destination: Destination) => {
    const ids = chosen.map(({ id }) => id)
    switch (destination.kind) {
      case 'category':
        assign.reset()
        move.run({ ids, category: destination.category }, unmark)
        break
      case 'account':
        move.reset()
        assign.run({ ids, account: destination.account }, unmark)
        break
      default:
        destination satisfies never
    }
  }

  return (
    <Panel title={ENTRY_TEXTS.title}>
      <FilterBar
        filter={filter}
        categories={categories}
        onChange={setFilter}
        onSearch={() => setIsSearching(true)}
        order={order}
        onOrder={chooseOrder}
      />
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
              transactions={inOrder(data.transactions)}
              count={data.count}
              categories={categories}
              closed={closed}
              selected={selected}
              onSelect={mark}
              remove={remove}
              onEdit={setEdited}
              onProve={setProved}
            />
          )
        }
      </Loaded>
      {selected.size > 0 && !closed && (
        <SelectionBar
          chosen={chosen}
          categories={categories}
          move={{
            run: moveAndUnmark,
            isRunning: move.isRunning || assign.isRunning,
            failure: move.failure ?? assign.failure,
            reset: () => {
              move.reset()
              assign.reset()
            },
          }}
          remove={remove}
          onClear={() => mark(NOTHING)}
        />
      )}
      {selected.size === 0 && deletion.deleted.length > 0 && <UndoNote deletion={deletion} />}
      {isSearching && (
        <SearchDialog
          filter={filter}
          categories={categories}
          onClose={() => setIsSearching(false)}
        />
      )}
      {proved !== undefined && (
        <ReceiptDialog transaction={proved} onClose={() => setProved(undefined)} />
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
