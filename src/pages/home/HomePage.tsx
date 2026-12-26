import { useRef, useState } from 'react'

import { BATCH_TEXTS } from '../../constants/batch'
import { ENTRY_TEXTS } from '../../constants/entries'
import { HOME_TEXTS } from '../../constants/home'
import { type Category, useCategories } from '../../hooks/useCategories'
import { type Deletion, useDeletion } from '../../hooks/useDeletion'
import { type MonthSelection, useMonth } from '../../hooks/useMonth'
import {
  type Filter,
  NO_FILTER,
  type Sheet,
  type Transaction,
  useSheet,
} from '../../hooks/useTransactions'
import { monthOf } from '../../lib/format'
import { CouponButton } from '../coupon/CouponButton'
import { Button } from '../shared/Button'
import { Loaded } from '../shared/Loaded'
import { MonthPicker } from '../shared/MonthPicker'
import { PageTitle } from '../shared/PageTitle'
import { ChangesPanel } from './ChangesPanel'
import { EntryDialog } from './EntryDialog'
import styles from './HomePage.module.css'
import { ImportEntries } from './ImportEntries'
import { MonthActions } from './MonthActions'
import { MonthSummary } from './MonthSummary'
import { PressurePanel } from './PressurePanel'
import { SpendingPanel } from './SpendingPanel'
import { TransactionsPanel } from './TransactionsPanel'
import { UpcomingPanel } from './UpcomingPanel'

/** Entries of a month, and where the money went. */
export function HomePage() {
  const month = useMonth()
  return <Loaded remote={month}>{(selection) => <MonthPage selection={selection} />}</Loaded>
}

function MonthPage({ selection }: { readonly selection: MonthSelection }) {
  const [isAdding, setIsAdding] = useState(false)
  const [isImporting, setIsImporting] = useState(false)
  const categories = useCategories()
  const sheet = useSheet(selection.month)
  const deletion = useDeletion()
  return (
    <>
      <PageTitle
        actions={
          <>
            <MonthPicker selection={selection} />
            <CouponButton />
            <Button onClick={() => setIsImporting(true)}>{BATCH_TEXTS.import}</Button>
            <Button kind="primary" onClick={() => setIsAdding(true)}>
              {ENTRY_TEXTS.add}
            </Button>
          </>
        }
      >
        {HOME_TEXTS.title}
      </PageTitle>
      <Loaded remote={categories}>
        {(list) => (
          <>
            <Loaded remote={sheet}>
              {(data) => (
                <Month
                  // The key forgets the filter of another month.
                  key={data.month}
                  sheet={data}
                  isCurrent={data.month === selection.current}
                  isAhead={data.month > selection.current}
                  categories={list}
                  deletion={{ ...deletion, deleted: deletedIn(selection, deletion.deleted) }}
                />
              )}
            </Loaded>
            {isAdding && (
              <EntryDialog
                month={selection.month}
                categories={list}
                onClose={() => setIsAdding(false)}
              />
            )}
            {isImporting && (
              <ImportEntries categories={list} onClose={() => setIsImporting(false)} />
            )}
          </>
        )}
      </Loaded>
    </>
  )
}

/**
 * What was deleted from the month on the screen. A month that lost its last entry is
 * gone: the page then shows another one, where the person can still change their mind.
 */
function deletedIn(
  { month, months }: MonthSelection,
  deleted: readonly Transaction[],
): readonly Transaction[] {
  const [first] = deleted
  const from = first && monthOf(first.date)
  return from === undefined || from === month || !months.includes(from) ? deleted : []
}

function Month({
  sheet,
  isCurrent,
  isAhead,
  categories,
  deletion,
}: {
  readonly sheet: Sheet
  readonly isCurrent: boolean
  /** A month that did not start has only what is scheduled: nothing to compare. */
  readonly isAhead: boolean
  readonly categories: readonly Category[]
  readonly deletion: Deletion
}) {
  const [filter, setFilter] = useState<Filter>(NO_FILTER)
  const list = useRef<HTMLDivElement>(null)
  const openCategory = (category: string) => {
    setFilter({ ...NO_FILTER, category, direction: 'saida' })
    list.current?.querySelector('section')?.focus() // which also brings it into view
  }
  return (
    <>
      {sheet.closed && <p className={styles.closed}>{HOME_TEXTS.closed}</p>}
      <MonthSummary summary={sheet.summary} />
      <MonthActions sheet={sheet} />
      {isCurrent && <UpcomingPanel />}
      <SpendingPanel spending={sheet.spending} categories={categories} onChoose={openCategory} />
      {!isAhead && <ChangesPanel month={sheet.month} categories={categories} />}
      <PressurePanel month={sheet.month} onChoose={openCategory} />
      <div ref={list}>
        <TransactionsPanel
          month={sheet.month}
          closed={sheet.closed}
          categories={categories}
          filter={filter}
          onFilter={setFilter}
          deletion={deletion}
        />
      </div>
    </>
  )
}
