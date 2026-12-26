import { useState } from 'react'

import { COUPON_TEXTS } from '../../constants/coupons'
import { FORM_TEXTS } from '../../constants/fields'
import { useCoupon, useRemoveCoupon } from '../../hooks/useCoupons'
import { formatCents, formatDate } from '../../lib/format'
import { Button } from '../shared/Button'
import { ConfirmButton } from '../shared/ConfirmButton'
import { Dialog } from '../shared/Dialog'
import { Loaded } from '../shared/Loaded'
import { CouponItems } from './CouponItems'
import styles from './CouponDialog.module.css'

/**
 * Shows what was bought with an entry.
 *
 * @param props.id - identifier of the entry
 * @param props.name - tells the entry from the others
 * @param props.closed - what is in a closed month cannot be removed
 */
export function ItemsButton({
  id,
  name,
  closed,
}: {
  readonly id: string
  readonly name: string
  readonly closed: boolean
}) {
  const [isOpen, setIsOpen] = useState(false)
  return (
    <>
      <Button kind="quiet" aria-label={COUPON_TEXTS.viewOf(name)} onClick={() => setIsOpen(true)}>
        {COUPON_TEXTS.view}
      </Button>
      {isOpen && <CouponDialog id={id} closed={closed} onClose={() => setIsOpen(false)} />}
    </>
  )
}

function CouponDialog({
  id,
  closed,
  onClose,
}: {
  readonly id: string
  readonly closed: boolean
  readonly onClose: () => void
}) {
  const coupon = useCoupon(id)
  const remove = useRemoveCoupon()
  return (
    <Dialog title={COUPON_TEXTS.title} size="wide" onClose={onClose}>
      <Loaded remote={coupon}>
        {({ store, date, totalCents, items }) => (
          <>
            <p className={styles.summary}>
              {store}
              <span>{COUPON_TEXTS.summary(formatDate(date), formatCents(totalCents))}</span>
            </p>
            <CouponItems items={items} />
          </>
        )}
      </Loaded>
      <div className={styles.buttons}>
        {!closed && (
          <ConfirmButton
            kind="quiet"
            label={COUPON_TEXTS.remove}
            title={COUPON_TEXTS.remove}
            question={COUPON_TEXTS.removeQuestion}
            confirm={COUPON_TEXTS.remove}
            change={{ ...remove, run: (input) => remove.run(input, onClose) }}
            input={id}
          />
        )}
        <Button onClick={onClose}>{FORM_TEXTS.close}</Button>
      </div>
    </Dialog>
  )
}
