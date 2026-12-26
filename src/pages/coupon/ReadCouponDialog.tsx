import { useState } from 'react'

import { COUPON_TEXTS } from '../../constants/coupons'
import { FILE_KINDS } from '../../constants/files'
import { type ReviewedCoupon, useReadCouponFile, useReadCouponLink } from '../../hooks/useCoupons'
import { canReadCodes } from '../../hooks/useQrCamera'
import { Button } from '../shared/Button'
import { UploadDialog } from '../shared/UploadDialog'
import { CameraView } from './CameraView'
import { LinkForm } from './LinkForm'
import styles from './ReadCouponDialog.module.css'

/**
 * Reads a coupon from the camera, from a link or from a file.
 *
 * @param props.onRead - receives the coupon, which is still not recorded
 */
export function ReadCouponDialog({
  onRead,
  onClose,
}: {
  readonly onRead: (coupon: ReviewedCoupon) => void
  readonly onClose: () => void
}) {
  const [link, setLink] = useState('')
  const [isLooking, setIsLooking] = useState(false)
  const readLink = useReadCouponLink()
  const readFile = useReadCouponFile()
  const readFound = (found: string) => {
    setIsLooking(false)
    setLink(found) // it stays there, to be opened when the tax office refuses it
    readLink.run(found, onRead)
  }
  return (
    <UploadDialog
      title={COUPON_TEXTS.title}
      note={COUPON_TEXTS.note}
      accept={FILE_KINDS.coupon}
      change={{
        ...readFile,
        run: ([file], onDone) => file !== undefined && readFile.run(file, onDone),
      }}
      onDone={onRead}
      onClose={onClose}
    >
      <div className={styles.ways}>
        {canReadCodes() ? (
          <Button onClick={() => setIsLooking(!isLooking)}>
            {isLooking ? COUPON_TEXTS.closeCamera : COUPON_TEXTS.openCamera}
          </Button>
        ) : (
          <p className={styles.note}>{COUPON_TEXTS.noCamera}</p>
        )}
        {isLooking && <CameraView onFound={readFound} />}
        <LinkForm link={link} onType={setLink} change={readLink} onRead={onRead} />
        <p className={styles.note}>{COUPON_TEXTS.fileNote}</p>
      </div>
    </UploadDialog>
  )
}
