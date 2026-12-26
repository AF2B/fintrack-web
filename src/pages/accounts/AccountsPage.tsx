import { useState } from 'react'

import { ACCOUNT_TEXTS, TRANSFER_ACCOUNTS } from '../../constants/accounts'
import { type Account, type Transfer, useAccounts } from '../../hooks/useAccounts'
import { Button } from '../shared/Button'
import { Loaded } from '../shared/Loaded'
import { PageTitle } from '../shared/PageTitle'
import { AccountDialog } from './AccountDialog'
import { AccountsPanel } from './AccountsPanel'
import { StatementsPanel } from './StatementsPanel'
import { type Payment, TransferDialog } from './TransferDialog'
import { TransfersPanel } from './TransfersPanel'

/** Dialog that is open. */
type Open =
  | { readonly kind: 'account'; readonly account: Account | undefined }
  | { readonly kind: 'transfer'; readonly payment: Payment | undefined }
  | { readonly kind: 'correction'; readonly transfer: Transfer }

/** Where the money of a person is, and how it moves between those places. */
export function AccountsPage() {
  const accounts = useAccounts()
  return <Loaded remote={accounts}>{(list) => <Accounts accounts={list} />}</Loaded>
}

function Accounts({ accounts }: { readonly accounts: readonly Account[] }) {
  const [open, setOpen] = useState<Open>()
  const inUse = accounts.filter(({ removed }) => !removed)
  const canTransfer = inUse.length >= TRANSFER_ACCOUNTS
  const close = () => setOpen(undefined)
  return (
    <>
      <PageTitle
        actions={
          <>
            {canTransfer && (
              <Button onClick={() => setOpen({ kind: 'transfer', payment: undefined })}>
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
      {inUse
        .filter(({ card }) => card !== undefined)
        .map((card) => (
          <StatementsPanel
            key={card.id}
            card={card}
            onPay={
              canTransfer
                ? (amountCents) =>
                    setOpen({ kind: 'transfer', payment: { to: card.id, amountCents } })
                : undefined
            }
          />
        ))}
      <TransfersPanel
        accounts={accounts}
        onEdit={(transfer) => setOpen({ kind: 'correction', transfer })}
      />
      {open?.kind === 'account' && <AccountDialog account={open.account} onClose={close} />}
      {open?.kind === 'transfer' && (
        <TransferDialog accounts={inUse} payment={open.payment} onClose={close} />
      )}
      {open?.kind === 'correction' && (
        <TransferDialog
          // A removed account stays in the transfers that it already has.
          accounts={accounts.filter(
            ({ id, removed }) => !removed || id === open.transfer.from || id === open.transfer.to,
          )}
          transfer={open.transfer}
          onClose={close}
        />
      )}
    </>
  )
}
