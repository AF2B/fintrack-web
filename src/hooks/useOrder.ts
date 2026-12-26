import { useMemo, useState } from 'react'

import type { Transaction } from './useTransactions'

/** Ways to order the entries of a month. The first is how the server sends them. */
export const ORDERS = ['oldest', 'newest', 'largest'] as const

/** Order of the entries of a month. */
export type Order = (typeof ORDERS)[number]

/** Order that a person chose, and what puts a list in it. */
export type OrderChoice = {
  readonly order: Order
  readonly choose: (order: Order) => void
  readonly apply: (transactions: readonly Transaction[]) => readonly Transaction[]
}

/** Keeps the order of a list of entries. */
export function useOrder(): OrderChoice {
  const [order, choose] = useState<Order>(ORDERS[0])
  return useMemo(
    () => ({ order, choose, apply: (transactions) => inOrder(transactions, order) }),
    [order],
  )
}

/** The amounts of the same size, and the entries of the same day, keep their order. */
function inOrder(transactions: readonly Transaction[], order: Order): readonly Transaction[] {
  switch (order) {
    case 'oldest':
      return transactions
    case 'newest':
      return transactions.toSorted((left, right) => right.date.localeCompare(left.date))
    case 'largest':
      return transactions.toSorted((left, right) => right.amountCents - left.amountCents)
    default:
      return order satisfies never
  }
}
