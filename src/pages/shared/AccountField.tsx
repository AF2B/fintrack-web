import { ACCOUNT_TEXTS } from '../../constants/accounts'
import { useAccounts } from '../../hooks/useAccounts'
import { selectableAccounts } from './accountName'
import { Field } from './Form'
import { optionName } from './optionName'

/**
 * Account of an entry. Who has no account never sees the field.
 *
 * @param props.initial - account that the entry has, or an empty text
 */
export function AccountField({
  initial,
  invalid,
}: {
  readonly initial: string
  readonly invalid: readonly string[]
}) {
  const accounts = useAccounts()
  const options = accounts.status === 'success' ? selectableAccounts(accounts.data, initial) : []
  if (options.length === 0) {
    // Saving before the accounts arrive must not take the entry out of its own.
    return <input type="hidden" name="account" value={initial} />
  }
  return (
    <Field name="account" invalid={invalid}>
      {(control) => (
        <select {...control} defaultValue={initial}>
          <option value="">{ACCOUNT_TEXTS.none}</option>
          {options.map(({ id, name, removed }) => (
            <option key={id} value={id}>
              {optionName(name, removed)}
            </option>
          ))}
        </select>
      )}
    </Field>
  )
}
