import { useState } from 'react'

import { ACCOUNT_TEXTS } from '../../constants/accounts'
import { ENTRY_TEXTS } from '../../constants/entries'
import { FIELD_LABELS, FORM_TEXTS } from '../../constants/fields'
import { type Account, useAccountNames } from '../../hooks/useAccounts'
import type { Category } from '../../hooks/useCategories'
import type { Change } from '../../hooks/useChange'
import type { Transaction } from '../../hooks/useTransactions'
import { selectableAccounts } from '../shared/accountName'
import { Button } from '../shared/Button'
import { categoryLabel, selectableCategories } from '../shared/categoryLabel'
import { ConfirmButton } from '../shared/ConfirmButton'
import { FailureNote } from '../shared/FailureNote'
import styles from './SelectionBar.module.css'

/** Where the marked entries go. An empty account is none. */
export type Destination =
  | { readonly kind: 'category'; readonly category: string }
  | { readonly kind: 'account'; readonly account: string }

/**
 * What a person can do to every marked entry.
 *
 * @param props.chosen - marked entries that are on the screen
 * @param props.move - changes the category or the account of the marked entries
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
  readonly move: Change<Destination>
  readonly remove: Change<readonly Transaction[]>
  readonly onClear: () => void
}) {
  const accounts = selectableAccounts(useAccountNames())
  const [option, setOption] = useState('')
  const choices = listChoices(categories, accounts)
  const destination = choices.find((choice) => choice.option === option)?.destination
  const isEmpty = chosen.length === 0
  return (
    <div className={styles.bar}>
      <div className={styles.row}>
        <output className={styles.count}>{ENTRY_TEXTS.marked(chosen.length)}</output>
        <select
          className={styles.category}
          aria-label={ENTRY_TEXTS.moveTo}
          value={option}
          onChange={(event) => setOption(event.target.value)}
        >
          <option value="">{ENTRY_TEXTS.moveTo}</option>
          <optgroup label={FIELD_LABELS.category}>
            <Options kind="category" choices={choices} />
          </optgroup>
          {accounts.length > 0 && (
            <optgroup label={FIELD_LABELS.account}>
              <Options kind="account" choices={choices} />
            </optgroup>
          )}
        </select>
        <Button
          disabled={isEmpty || destination === undefined || move.isRunning}
          onClick={() => destination !== undefined && move.run(destination)}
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

/** Destination as a line of the list. */
type Choice = {
  readonly option: string
  readonly label: string
  readonly destination: Destination
}

function Options({
  kind,
  choices,
}: {
  readonly kind: Destination['kind']
  readonly choices: readonly Choice[]
}) {
  return choices
    .filter(({ destination }) => destination.kind === kind)
    .map(({ option, label }) => (
      <option key={option} value={option}>
        {label}
      </option>
    ))
}

function listChoices(
  categories: readonly Category[],
  accounts: readonly Account[],
): readonly Choice[] {
  const places = [{ id: '', name: ACCOUNT_TEXTS.none }, ...accounts]
  return [
    ...selectableCategories(categories).map(({ id }) => ({
      option: `category:${id}`,
      label: categoryLabel(categories, id),
      destination: { kind: 'category', category: id } as const,
    })),
    ...places.map(({ id, name }) => ({
      option: `account:${id}`,
      label: name,
      destination: { kind: 'account', account: id } as const,
    })),
  ]
}
