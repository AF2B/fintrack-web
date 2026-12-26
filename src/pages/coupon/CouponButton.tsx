import { useState } from 'react'

import { COUPON_TEXTS } from '../../constants/coupons'
import { useCategories } from '../../hooks/useCategories'
import type { ReviewedCoupon } from '../../hooks/useCoupons'
import { Button } from '../shared/Button'
import { Loaded } from '../shared/Loaded'
import { ReadCouponDialog } from './ReadCouponDialog'
import { RecordCouponDialog } from './RecordCouponDialog'

/** Reads a coupon, and then records it. */
export function CouponButton() {
  const [isOpen, setIsOpen] = useState(false)
  const [reviewed, setReviewed] = useState<ReviewedCoupon>()
  const categories = useCategories()
  const close = () => {
    setIsOpen(false)
    setReviewed(undefined)
  }
  return (
    <>
      <Button onClick={() => setIsOpen(true)}>{COUPON_TEXTS.title}</Button>
      {isOpen && reviewed === undefined && (
        <ReadCouponDialog onRead={setReviewed} onClose={close} />
      )}
      {reviewed !== undefined && (
        <Loaded remote={categories}>
          {(list) => <RecordCouponDialog reviewed={reviewed} categories={list} onClose={close} />}
        </Loaded>
      )}
    </>
  )
}
