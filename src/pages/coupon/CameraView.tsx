import { COUPON_TEXTS } from '../../constants/coupons'
import { useQrCamera } from '../../hooks/useQrCamera'
import styles from './CameraView.module.css'

/**
 * What the camera sees, while it looks for the QR code.
 *
 * @param props.onFound - receives the link of the code
 */
export function CameraView({ onFound }: { readonly onFound: (link: string) => void }) {
  const { video, hasFailed } = useQrCamera(onFound)
  if (hasFailed) {
    return <p role="alert">{COUPON_TEXTS.cameraFailed}</p>
  }
  return (
    <figure className={styles.camera}>
      <video ref={video} muted playsInline aria-label={COUPON_TEXTS.camera} />
      <figcaption>{COUPON_TEXTS.aim}</figcaption>
    </figure>
  )
}
