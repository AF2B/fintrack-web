import { useAccounts } from '../../hooks/useAccounts'
import { accountName } from './accountName'
import table from './Table.module.css'

/**
 * Second line of a cell, with the name of an account. Silent until the accounts are
 * known: before that, any of them would look removed.
 *
 * @param props.id - account of the item; an empty text shows nothing
 */
export function AccountDetail({ id }: { readonly id: string }) {
  const accounts = useAccounts()
  if (id === '' || accounts.status !== 'success') {
    return null
  }
  return <span className={table.detail}>{accountName(accounts.data, id)}</span>
}
