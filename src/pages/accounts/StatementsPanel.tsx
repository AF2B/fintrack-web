import { useState } from 'react'

import { ACCOUNT_TEXTS } from '../../constants/accounts'
import { ENTRY_TEXTS } from '../../constants/entries'
import { FIELD_LABELS } from '../../constants/fields'
import { type Account, type Statement, useStatements } from '../../hooks/useAccounts'
import { formatCents, formatDate } from '../../lib/format'
import { Button } from '../shared/Button'
import { Loaded } from '../shared/Loaded'
import { Panel } from '../shared/Panel'
import table from '../shared/Table.module.css'
import { StatementDialog } from './StatementDialog'

/**
 * Statements of a credit card.
 *
 * @param props.onPay - starts the payment; missing when no account can pay
 */
export function StatementsPanel({
  card,
  onPay,
}: {
  readonly card: Account
  readonly onPay: ((amountCents: number) => void) | undefined
}) {
  const statements = useStatements(card.id)
  const [opened, setOpened] = useState<Statement>()
  return (
    <Panel title={ACCOUNT_TEXTS.statementsOf(card.name)}>
      <p>{ACCOUNT_TEXTS.statementNote}</p>
      <Loaded remote={statements}>
        {(list) => (
          <div className={table.frame}>
            <table className={`${table.table} ${table.stacked}`}>
              <thead>
                <tr>
                  <th scope="col">{ACCOUNT_TEXTS.dueOn}</th>
                  <th scope="col" className={table.number}>
                    {FIELD_LABELS.amount_cents}
                  </th>
                  <th scope="col">{ACCOUNT_TEXTS.closesOn}</th>
                  <th scope="col">{ACCOUNT_TEXTS.state}</th>
                  <th scope="col" className={table.actions}>
                    {ENTRY_TEXTS.actions}
                  </th>
                </tr>
              </thead>
              <tbody>
                {list.map((statement, index) => {
                  const dueOn = formatDate(statement.dueOn)
                  const {
                    amountCents,
                    remainingCents,
                    scheduledCents,
                    carriedCents,
                    payableCents,
                  } = statement
                  const isPartlyPaid = remainingCents > 0 && remainingCents < amountCents
                  return (
                    <tr key={statement.closesOn}>
                      <th scope="row" data-label={ACCOUNT_TEXTS.dueOn} className={table.date}>
                        {dueOn}
                      </th>
                      <td data-label={FIELD_LABELS.amount_cents} className={table.number}>
                        {formatCents(amountCents)}
                      </td>
                      <td data-label={ACCOUNT_TEXTS.closesOn} className={table.date}>
                        {formatDate(statement.closesOn)}
                      </td>
                      <td data-label={ACCOUNT_TEXTS.state} className={table.muted}>
                        {stateOf(statement, list[index - 1])}
                        {isPartlyPaid && (
                          <span className={table.detail}>
                            {ACCOUNT_TEXTS.remaining(formatCents(remainingCents))}
                          </span>
                        )}
                        {remainingCents > 0 && scheduledCents > 0 && (
                          <span className={table.detail}>
                            {ACCOUNT_TEXTS.scheduledPart(formatCents(scheduledCents))}
                          </span>
                        )}
                        {carriedCents > 0 && (
                          <span className={table.detail}>
                            {ACCOUNT_TEXTS.carried(formatCents(carriedCents))}
                          </span>
                        )}
                      </td>
                      <td className={table.actions}>
                        {statement.count > 0 && (
                          <Button
                            kind="quiet"
                            aria-label={ACCOUNT_TEXTS.entriesOf(dueOn)}
                            onClick={() => setOpened(statement)}
                          >
                            {ACCOUNT_TEXTS.entries}
                          </Button>
                        )}
                        {onPay !== undefined && payableCents > 0 && (
                          <Button
                            kind="quiet"
                            aria-label={ACCOUNT_TEXTS.payOf(dueOn)}
                            onClick={() => onPay(payableCents)}
                          >
                            {ACCOUNT_TEXTS.pay}
                          </Button>
                        )}
                      </td>
                    </tr>
                  )
                })}
              </tbody>
            </table>
          </div>
        )}
      </Loaded>
      {opened !== undefined && (
        <StatementDialog card={card} statement={opened} onClose={() => setOpened(undefined)} />
      )}
    </Panel>
  )
}

function stateOf(statement: Statement, previous: Statement | undefined): string {
  if (statement.closed) {
    if (statement.amountCents <= 0 || statement.remainingCents > 0) {
      return ACCOUNT_TEXTS.closed
    }
    return statement.scheduledCents > 0 ? ACCOUNT_TEXTS.scheduled : ACCOUNT_TEXTS.paid
  }
  // The open statement comes right after the last closed one.
  return (previous?.closed ?? true) ? ACCOUNT_TEXTS.open : ACCOUNT_TEXTS.next
}
