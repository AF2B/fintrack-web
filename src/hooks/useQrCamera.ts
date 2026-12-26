import { type RefObject, useEffect, useRef, useState } from 'react'

import { canReadCodes, findLink } from '../lib/qrCamera'

export { canReadCodes }

/** Camera that is open while the component is on the screen. */
export type QrCamera = {
  readonly video: RefObject<HTMLVideoElement>
  /** The person refused it, or there is none. */
  readonly hasFailed: boolean
}

/**
 * Opens the camera, and closes it once it sees the link of a QR code.
 *
 * @param onFound - receives the link
 */
export function useQrCamera(onFound: (link: string) => void): QrCamera {
  const video = useRef<HTMLVideoElement>(null)
  const [hasFailed, setHasFailed] = useState(false)
  const latest = useRef(onFound)
  useEffect(() => {
    latest.current = onFound
  })

  useEffect(() => {
    const screen = video.current
    if (screen === null) {
      return undefined
    }
    const closing = new AbortController()
    findLink(screen, closing.signal).then(
      (link) => !closing.signal.aborted && latest.current(link),
      () => !closing.signal.aborted && setHasFailed(true),
    )
    return () => closing.abort()
  }, [])
  return { video, hasFailed }
}
