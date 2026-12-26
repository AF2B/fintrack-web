import { ACCOUNT_TEXTS } from '../../constants/accounts'
import { DIRECTION_LABELS, ENTRY_TEXTS, ORDER_LABELS } from '../../constants/entries'
import { FIELD_LABELS } from '../../constants/fields'
import { useAccountNames } from '../../hooks/useAccounts'
import type { Category } from '../../hooks/useCategories'
import { type Order, ORDERS } from '../../hooks/useOrder'
import { DIRECTIONS, type Filter, NO_ACCOUNT, NO_FILTER } from '../../hooks/useTransactions'
import { Button } from '../shared/Button'
import { categoryLabel } from '../shared/categoryLabel'
import { optionName } from '../shared/optionName'
import styles from './FilterBar.module.css'

/** Narrows the list of entries, and orders it. */
export function FilterBar({
  filter,
  categories,
  onChange,
  onSearch,
  order,
  onOrder,
}: {
  readonly filter: Filter
  readonly categories: readonly Category[]
  readonly onChange: (filter: Filter) => void
  /** Looks for the same thing in every month. */
  readonly onSearch: () => void
  readonly order: Order
  readonly onOrder: (order: Order) => void
}) {
  const accounts = useAccountNames()
  const isFiltering = Object.values(filter).some((value) => value !== '')
  return (
    <search aria-label={ENTRY_TEXTS.filter} className={styles.bar}>
      <label>
        {ENTRY_TEXTS.search}
        <input
          type="search"
          placeholder={ENTRY_TEXTS.searchHint}
          value={filter.search}
          onChange={(event) => onChange({ ...filter, search: event.target.value })}
        />
      </label>
      <label>
        {FIELD_LABELS.category}
        <select
          value={filter.category}
          onChange={(event) => onChange({ ...filter, category: event.target.value })}
        >
          <option value="">{ENTRY_TEXTS.all}</option>
          {categories.map(({ id, removed }) => (
            <option key={id} value={id}>
              {optionName(categoryLabel(categories, id), removed)}
            </option>
          ))}
        </select>
      </label>
      {accounts.length > 0 && (
        <label>
          {FIELD_LABELS.account}
          <select
            value={filter.account}
            onChange={(event) => onChange({ ...filter, account: event.target.value })}
          >
            <option value="">{ACCOUNT_TEXTS.all}</option>
            <option value={NO_ACCOUNT}>{ACCOUNT_TEXTS.none}</option>
            {accounts.map(({ id, name, removed }) => (
              <option key={id} value={id}>
                {optionName(name, removed)}
              </option>
            ))}
          </select>
        </label>
      )}
      <label>
        {FIELD_LABELS.direction}
        <select
          value={filter.direction}
          onChange={(event) =>
            onChange({
              ...filter,
              direction: DIRECTIONS.find((code) => code === event.target.value) ?? '',
            })
          }
        >
          <option value="">{ENTRY_TEXTS.allDirections}</option>
          {DIRECTIONS.map((direction) => (
            <option key={direction} value={direction}>
              {DIRECTION_LABELS[direction]}
            </option>
          ))}
        </select>
      </label>
      <label>
        {ENTRY_TEXTS.from}
        <input
          type="date"
          value={filter.from}
          onChange={(event) => onChange({ ...filter, from: event.target.value })}
        />
      </label>
      <label>
        {ENTRY_TEXTS.to}
        <input
          type="date"
          value={filter.to}
          onChange={(event) => onChange({ ...filter, to: event.target.value })}
        />
      </label>
      <label>
        {ENTRY_TEXTS.order}
        <select
          value={order}
          onChange={(event) =>
            onOrder(ORDERS.find((code) => code === event.target.value) ?? ORDERS[0])
          }
        >
          {ORDERS.map((code) => (
            <option key={code} value={code}>
              {ORDER_LABELS[code]}
            </option>
          ))}
        </select>
      </label>
      {isFiltering && (
        <>
          <Button onClick={() => onChange(NO_FILTER)}>{ENTRY_TEXTS.clearFilter}</Button>
          <Button onClick={onSearch}>{ENTRY_TEXTS.everyMonth}</Button>
        </>
      )}
    </search>
  )
}
