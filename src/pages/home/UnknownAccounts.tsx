import { BATCH_TEXTS } from '../../constants/batch'
import { useCreateAccount } from '../../hooks/useAccounts'
import type { ReviewedEntry } from '../../hooks/useBatch'
import { Button } from '../shared/Button'
import { FailureNote } from '../shared/FailureNote'
import styles from './ReviewDialog.module.css'

/**
 * Offers to create the accounts that only the file knows. Silent when there is none.
 *
 * @param props.onCreate - receives the name and the identifier of a new account
 */
export function UnknownAccounts({
  entries,
  onCreate,
}: {
  readonly entries: readonly ReviewedEntry[]
  readonly onCreate: (name: string, id: string) => void
}) {
  const create = useCreateAccount()
  const names = unknownNames(entries)
  if (names.length === 0) {
    return null
  }
  return (
    <div className={styles.unknown}>
      <p>{BATCH_TEXTS.unknownAccounts}</p>
      {create.failure !== undefined && <FailureNote failure={create.failure} />}
      <div className={styles.names}>
        {names.map((name) => (
          <Button
            key={name}
            disabled={create.isRunning}
            onClick={() =>
              create.run({ name, initialCents: 0, card: undefined }, (id) => onCreate(name, id))
            }
          >
            {BATCH_TEXTS.createAccount(name)}
          </Button>
        ))}
      </div>
    </div>
  )
}

/** Tells whether two names are of the same account: the ledger ignores the case. */
export function isSameName(left: string, right: string): boolean {
  return left.toLocaleLowerCase('pt-BR') === right.toLocaleLowerCase('pt-BR')
}

function unknownNames(entries: readonly ReviewedEntry[]): readonly string[] {
  const names: string[] = []
  for (const { unknownAccount } of entries) {
    if (
      unknownAccount !== undefined &&
      !names.some((name) => isSameName(name, unknownAccount.name))
    ) {
      names.push(unknownAccount.name)
    }
  }
  return names
}
