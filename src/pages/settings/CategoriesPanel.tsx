import { useState } from 'react'

import { ENTRY_TEXTS } from '../../constants/entries'
import { FIELD_LABELS } from '../../constants/fields'
import { SETTINGS_TEXTS } from '../../constants/settings'
import { type Category, useCategories, useRemoveCategory } from '../../hooks/useCategories'
import { Button } from '../shared/Button'
import { ConfirmButton } from '../shared/ConfirmButton'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'
import { CategoryDialog } from './CategoryDialog'

/** Categories that new entries can use. */
export function CategoriesPanel() {
  const categories = useCategories()
  const [isAdding, setIsAdding] = useState(false)
  return (
    <Panel
      title={SETTINGS_TEXTS.categories}
      actions={<Button onClick={() => setIsAdding(true)}>{SETTINGS_TEXTS.addCategory}</Button>}
    >
      <Loaded remote={categories}>
        {(list) => <CategoryTable categories={list.filter((category) => !category.removed)} />}
      </Loaded>
      {isAdding && <CategoryDialog onClose={() => setIsAdding(false)} />}
    </Panel>
  )
}

function CategoryTable({ categories }: { readonly categories: readonly Category[] }) {
  const remove = useRemoveCategory()
  return (
    <div className={table.frame}>
      <table className={table.table}>
        <thead>
          <tr>
            <th scope="col">{FIELD_LABELS.label}</th>
            <th scope="col">{SETTINGS_TEXTS.origin}</th>
            <th scope="col" className={table.actions}>
              {ENTRY_TEXTS.actions}
            </th>
          </tr>
        </thead>
        <tbody>
          {categories.map((category) => (
            <tr key={category.id}>
              <td>{`${category.icon} ${category.label}`}</td>
              <td className={table.muted}>
                {category.custom ? SETTINGS_TEXTS.custom : SETTINGS_TEXTS.builtIn}
              </td>
              <td className={table.actions}>
                {category.custom && (
                  <ConfirmButton
                    kind="quiet"
                    label={SETTINGS_TEXTS.remove}
                    accessibleLabel={`${SETTINGS_TEXTS.remove} ${category.label}`}
                    title={SETTINGS_TEXTS.removeCategoryTitle}
                    question={SETTINGS_TEXTS.removeCategoryQuestion(category.label)}
                    confirm={SETTINGS_TEXTS.remove}
                    change={remove}
                    input={category.id}
                  />
                )}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}
