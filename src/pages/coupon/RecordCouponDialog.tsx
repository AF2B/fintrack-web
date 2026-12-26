import { COUPON_TEXTS } from '../../constants/coupons'
import { FORM_TEXTS } from '../../constants/fields'
import type { Category } from '../../hooks/useCategories'
import type { ReviewedCoupon } from '../../hooks/useCoupons'
import { formatCents, formatDate } from '../../lib/format'
import { Button } from '../shared/Button'
import { Dialog } from '../shared/Dialog'
import { CouponForm } from './CouponForm'
import { CouponItems } from './CouponItems'
import styles from './CouponDialog.module.css'

/** Records a coupon that was read, unless it already is in the ledger. */
export function RecordCouponDialog({
  reviewed,
  categories,
  onClose,
}: {
  readonly reviewed: ReviewedCoupon
  readonly categories: readonly Category[]
  readonly onClose: () => void
}) {
  const { coupon, recorded } = reviewed
  return (
    <Dialog title={COUPON_TEXTS.of(coupon.store)} size="wide" onClose={onClose}>
      <p className={styles.summary}>
        {COUPON_TEXTS.summary(formatDate(coupon.date), formatCents(coupon.totalCents))}
      </p>
      <details className={styles.items}>
        <summary>{COUPON_TEXTS.items(coupon.items.length)}</summary>
        <CouponItems items={coupon.items} />
      </details>
      {recorded === undefined ? (
        <CouponForm reviewed={reviewed} categories={categories} onClose={onClose} />
      ) : (
        <>
          <p>{COUPON_TEXTS.recorded(recorded.description, formatDate(recorded.date))}</p>
          <div className={styles.buttons}>
            <Button onClick={onClose}>{FORM_TEXTS.close}</Button>
          </div>
        </>
      )}
    </Dialog>
  )
}
