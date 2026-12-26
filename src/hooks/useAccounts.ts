import {
  type Account,
  type AccountInput,
  createAccount,
  createTransfer,
  deleteTransfer,
  fetchAccounts,
  fetchStatements,
  fetchTransfers,
  removeAccount,
  type Statement,
  type Transfer,
  updateAccount,
  updateTransfer,
} from '../lib/api/accounts'
import { useChange } from './useChange'
import { type Remote, useRemote } from './useRemote'

export type { Account, AccountInput, Statement, Transfer }

/** Loads every account, the removed ones included. */
export function useAccounts(): Remote<readonly Account[]> {
  return useRemote(['accounts'], fetchAccounts)
}

/**
 * Accounts for a screen that only names them, such as a list of entries. While they
 * load there is none, and the rest of the screen does not wait.
 */
export function useAccountNames(): readonly Account[] {
  const accounts = useAccounts()
  return accounts.status === 'success' ? accounts.data : []
}

/** Loads the statements of a credit card. */
export function useStatements(id: string): Remote<readonly Statement[]> {
  return useRemote(['statements', id], (signal) => fetchStatements(id, signal))
}

/** Loads the latest transfers. */
export function useTransfers(): Remote<readonly Transfer[]> {
  return useRemote(['transfers'], fetchTransfers)
}

/** Creates an account. */
export const useCreateAccount = () => useChange(createAccount)

/** Changes an account. */
export const useUpdateAccount = () => useChange(updateAccount)

/** Takes an account out of use. */
export const useRemoveAccount = () => useChange(removeAccount)

/** Moves money between accounts. */
export const useCreateTransfer = () => useChange(createTransfer)

/** Corrects a transfer. */
export const useUpdateTransfer = () => useChange(updateTransfer)

/** Deletes a transfer. */
export const useDeleteTransfer = () => useChange(deleteTransfer)
