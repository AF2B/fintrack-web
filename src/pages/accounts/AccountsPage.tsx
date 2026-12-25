import { useState } from 'react'

import { ACCOUNT_TEXTS, TRANSFER_ACCOUNTS } from '../../constants/accounts'
import { type Account, useAccounts } from '../../hooks/useAccounts'
import { Button } from '../shared/Button'
import { Loaded } from '../shared/Loaded'
import { PageTitle } from '../shared/PageTitle'
import { AccountDialog } from './AccountDialog'
import { AccountsPanel } from './AccountsPanel'
import { TransferDialog } from './TransferDialog'
import { TransfersPanel } from './TransfersPanel'

/** Dialog that is open. */
type Open =
  | { readonly kind: 'account'; readonly account: Account | undefined }
  | { readonly kind: 'transfer' }

/** Where the money of a person is, and how it moves between those places. */
export function AccountsPage() {
  const accounts = useAccounts()
  return <Loaded remote={accounts}>{(list) => <Accounts accounts={list} />}</Loaded>
}

function Accounts({ accounts }: { readonly accounts: readonly Account[] }) {
  const [open, setOpen] = useState<Open>()
  const inUse = accounts.filter(({ removed }) => !removed)
  const close = () => setOpen(undefined)
  return (
    <>
      <PageTitle
        actions={
          <>
            {inUse.length >= TRANSFER_ACCOUNTS && (
              <Button onClick={() => setOpen({ kind: 'transfer' })}>
                {ACCOUNT_TEXTS.transfer}
              </Button>
            )}
            <Button kind="primary" onClick={() => setOpen({ kind: 'account', account: undefined })}>
              {ACCOUNT_TEXTS.add}
            </Button>
          </>
        }
      >
        {ACCOUNT_TEXTS.title}
      </PageTitle>
      <AccountsPanel accounts={inUse} onEdit={(account) => setOpen({ kind: 'account', account })} />
      <TransfersPanel accounts={accounts} />
      {open?.kind === 'account' && <AccountDialog account={open.account} onClose={close} />}
      {open?.kind === 'transfer' && <TransferDialog accounts={inUse} onClose={close} />}
    </>
  )
}
