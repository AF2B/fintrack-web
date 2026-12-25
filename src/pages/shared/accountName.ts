import { ACCOUNT_TEXTS } from '../../constants/accounts'
import type { Account } from '../../hooks/useAccounts'

/** Names an account, even one that was removed. */
export function accountName(accounts: readonly Account[], id: string): string {
  return accounts.find((account) => account.id === id)?.name ?? ACCOUNT_TEXTS.unknown
}

/** Accounts that a new item can use, plus the one it already has. */
export function selectableAccounts(
  accounts: readonly Account[],
  current?: string,
): readonly Account[] {
  return accounts.filter((account) => !account.removed || account.id === current)
}
