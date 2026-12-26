import { useState } from 'react'

import {
  type Coupon,
  type CouponItem,
  fetchCoupon,
  readCouponFile,
  readCouponLink,
  removeCoupon,
  type ReviewedCoupon,
  saveCoupon,
} from '../lib/api/coupons'
import { createTransaction, type Entry } from '../lib/api/transactions'
import { type Change, useChange } from './useChange'
import { type Remote, useRemote } from './useRemote'

export type { Coupon, CouponItem, ReviewedCoupon }

/** Expense that receives the items of a coupon. */
export type CouponEntry = { readonly id: string; readonly date: string }

/** Where the items of a coupon go. */
export type CouponDestination =
  | { readonly kind: 'existing'; readonly entry: CouponEntry }
  | { readonly kind: 'new'; readonly key: string; readonly entry: Entry }

type CouponRecord = { readonly coupon: Coupon; readonly destination: CouponDestination }

/** Loads what was bought with an entry. */
export function useCoupon(id: string): Remote<Coupon> {
  return useRemote(['coupon', id], (signal) => fetchCoupon(id, signal))
}

/** Reads the coupon at the address of its QR code. */
export const useReadCouponLink = () => useChange(readCouponLink)

/** Reads the coupon of a file. */
export const useReadCouponFile = () => useChange(readCouponFile)

/**
 * Records a coupon, with its entry when there is none.
 *
 * @returns the change, and the entry that it created before the items failed: another
 *   attempt goes to that one
 */
export function useRecordCoupon(): Change<CouponRecord> & {
  readonly created: CouponEntry | undefined
} {
  const [created, setCreated] = useState<CouponEntry>()
  const change = useChange(async ({ coupon, destination }: CouponRecord) => {
    if (destination.kind === 'existing') {
      return saveCoupon(destination.entry.id, coupon)
    }
    const id = await createTransaction(destination)
    try {
      return await saveCoupon(id, coupon)
    } catch (error) {
      setCreated({ id, date: destination.entry.date })
      throw error
    }
  })
  return { ...change, created }
}

/** Forgets what was bought with an entry. */
export const useRemoveCoupon = () => useChange(removeCoupon)
