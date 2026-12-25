import { useState } from 'react'

import { ENTRY_TEXTS } from '../../constants/entries'
import { FORM_TEXTS } from '../../constants/fields'
import type { Category } from '../../hooks/useCategories'
import type { Change } from '../../hooks/useChange'
import type { Transaction } from '../../hooks/useTransactions'
import { Button } from '../shared/Button'
import { categoryLabel, selectableCategories } from '../shared/categoryLabel'
import { ConfirmButton } from '../shared/ConfirmButton'
import { FailureNote } from '../shared/FailureNote'
import styles from './SelectionBar.module.css'

/** Entries that move to a category. */
export type CategoryChange = { readonly ids: readonly string[]; readonly category: string }

/**
 * What a person can do to every marked entry.
 *
 * @param props.chosen - marked entries that are on the screen
 * @param props.move - moves entries to a category
 * @param props.remove - deletes entries, once the person confirms
 * @param props.onClear - unmarks everything
 */
export function SelectionBar({
  chosen,
  categories,
  move,
  remove,
  onClear,
}: {
  readonly chosen: readonly Transaction[]
  readonly categories: readonly Category[]
  readonly move: Change<CategoryChange>
  readonly remove: Change<readonly Transaction[]>
  readonly onClear: () => void
}) {
  const [category, setCategory] = useState('')
  const isEmpty = chosen.length === 0
  return (
    <div className={styles.bar}>
      <div className={styles.row}>
        <output className={styles.count}>{ENTRY_TEXTS.marked(chosen.length)}</output>
        <select
          className={styles.category}
          aria-label={ENTRY_TEXTS.newCategory}
          value={category}
          onChange={(event) => setCategory(event.target.value)}
        >
          <option value="">{ENTRY_TEXTS.newCategory}</option>
          {selectableCategories(categories).map(({ id }) => (
            <option key={id} value={id}>
              {categoryLabel(categories, id)}
            </option>
          ))}
        </select>
        <Button
          disabled={isEmpty || category === '' || move.isRunning}
          onClick={() => move.run({ ids: chosen.map(({ id }) => id), category })}
        >
          {ENTRY_TEXTS.move}
        </Button>
        {!isEmpty && (
          <ConfirmButton
            kind="danger"
            label={FORM_TEXTS.delete}
            accessibleLabel={ENTRY_TEXTS.deleteMarked}
            title={ENTRY_TEXTS.deleteTitle}
            question={ENTRY_TEXTS.deleteManyQuestion(chosen.length)}
            confirm={FORM_TEXTS.delete}
            change={remove}
            input={chosen}
          />
        )}
        <Button kind="quiet" onClick={onClear}>
          {ENTRY_TEXTS.unmark}
        </Button>
      </div>
      {move.failure !== undefined && <FailureNote failure={move.failure} />}
    </div>
  )
}
