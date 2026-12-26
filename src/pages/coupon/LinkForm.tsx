import type { FormEvent } from 'react'

import { COUPON_LIMITS, COUPON_TEXTS } from '../../constants/coupons'
import { TAX_OFFICE_UNAVAILABLE } from '../../constants/remote'
import type { Change } from '../../hooks/useChange'
import type { ReviewedCoupon } from '../../hooks/useCoupons'
import { Button } from '../shared/Button'
import { FailureNote } from '../shared/FailureNote'
import { Field } from '../shared/Form'
import styles from './LinkForm.module.css'

const NOTHING_INVALID: readonly string[] = []

/**
 * Link of a QR code, typed by a person or found by the camera.
 *
 * @param props.change - reads the coupon of the link
 */
export function LinkForm({
  link,
  onType,
  change,
  onRead,
}: {
  readonly link: string
  readonly onType: (link: string) => void
  readonly change: Change<string, ReviewedCoupon>
  readonly onRead: (coupon: ReviewedCoupon) => void
}) {
  const submit = (event: FormEvent) => {
    event.preventDefault()
    change.run(link.trim(), onRead)
  }
  return (
    <form onSubmit={submit} className={styles.form}>
      <div className={styles.row}>
        <Field name="link" invalid={NOTHING_INVALID}>
          {(control) => (
            <input
              {...control}
              type="url"
              required
              pattern="https?://.*"
              maxLength={COUPON_LIMITS.link}
              value={link}
              onChange={(event) => {
                change.reset()
                onType(event.target.value)
              }}
            />
          )}
        </Field>
        <Button type="submit" disabled={change.isRunning}>
          {change.isRunning ? COUPON_TEXTS.reading : COUPON_TEXTS.read}
        </Button>
      </div>
      {change.failure !== undefined && <FailureNote failure={change.failure} />}
      {/* Only then the server knows that the link is of a tax office. */}
      {change.failure?.code === TAX_OFFICE_UNAVAILABLE && (
        <a href={link} target="_blank" rel="noreferrer">
          {COUPON_TEXTS.openLink}
        </a>
      )}
    </form>
  )
}
