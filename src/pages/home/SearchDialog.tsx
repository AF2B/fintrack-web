import { ENTRY_TEXTS } from '../../constants/entries'
import { FORM_TEXTS } from '../../constants/fields'
import type { Category } from '../../hooks/useCategories'
import { useMonthChoice } from '../../hooks/useMonth'
import { type Filter, useSearch } from '../../hooks/useTransactions'
import { monthOf } from '../../lib/format'
import { Button } from '../shared/Button'
import { Dialog } from '../shared/Dialog'
import { FoundEntries } from '../shared/FoundEntries'
import { Loaded } from '../shared/Loaded'
import table from '../shared/Table.module.css'
import styles from './ReviewDialog.module.css'

/** Lists what matches a filter in every month, and opens the month of an entry. */
export function SearchDialog({
  filter,
  categories,
  onClose,
}: {
  readonly filter: Filter
  readonly categories: readonly Category[]
  readonly onClose: () => void
}) {
  const found = useSearch(filter)
  const choose = useMonthChoice((state) => state.choose)
  const open = (date: string) => {
    onClose()
    choose(monthOf(date))
  }
  return (
    <Dialog title={ENTRY_TEXTS.found} size="wide" onClose={onClose}>
      <Loaded remote={found}>
        {(data) =>
          data.count === 0 ? (
            <p className={table.empty}>{ENTRY_TEXTS.foundNothing}</p>
          ) : (
            <FoundEntries
              label={ENTRY_TEXTS.found}
              found={data}
              categories={categories}
              onOpen={open}
            />
          )
        }
      </Loaded>
      <div className={styles.buttons}>
        <Button onClick={onClose}>{FORM_TEXTS.close}</Button>
      </div>
    </Dialog>
  )
}
