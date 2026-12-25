import { useState } from 'react'

import { BATCH_TEXTS } from '../../constants/batch'
import { ENTRY_TEXTS } from '../../constants/entries'
import { HOME_TEXTS } from '../../constants/home'
import { type Category, useCategories } from '../../hooks/useCategories'
import { type MonthSelection, useMonth } from '../../hooks/useMonth'
import { type Sheet, useSheet } from '../../hooks/useTransactions'
import { Button } from '../shared/Button'
import { Loaded } from '../shared/Loaded'
import { MonthPicker } from '../shared/MonthPicker'
import { PageTitle } from '../shared/PageTitle'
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
  return (
    <>
      <PageTitle
        actions={
          <>
            <MonthPicker selection={selection} />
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
                  sheet={data}
                  isCurrent={data.month === selection.current}
                  categories={list}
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

function Month({
  sheet,
  isCurrent,
  categories,
}: {
  readonly sheet: Sheet
  readonly isCurrent: boolean
  readonly categories: readonly Category[]
}) {
  return (
    <>
      {sheet.closed && <p className={styles.closed}>{HOME_TEXTS.closed}</p>}
      <MonthSummary summary={sheet.summary} />
      <MonthActions sheet={sheet} />
      {isCurrent && <UpcomingPanel />}
      <SpendingPanel spending={sheet.spending} categories={categories} />
      <PressurePanel month={sheet.month} />
      {/* The key forgets the filter of another month. */}
      <TransactionsPanel
        key={sheet.month}
        month={sheet.month}
        closed={sheet.closed}
        categories={categories}
      />
    </>
  )
}
