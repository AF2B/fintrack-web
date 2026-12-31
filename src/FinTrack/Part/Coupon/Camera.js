/** Time between two looks at the image: short for a person, light for a phone. */
const LOOK_INTERVAL_MS = 200

/** A coupon may have other codes, such as the one of a payment. */
const LINK_PATTERN = /^https?:\/\//i

export const canReadCodes = () =>
  window.BarcodeDetector !== undefined && 'mediaDevices' in navigator

export const lookImpl = (video) => (found) => (failed) => () => {
  const closing = new AbortController()
  findLink(video, closing.signal).then(
    (link) => closing.signal.aborted || found(link)(),
    () => closing.signal.aborted || failed(),
  )
  return () => closing.abort()
}

async function findLink(video, signal) {
  const detector = new window.BarcodeDetector({ formats: ['qr_code'] })
  const stream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' } })
  try {
    signal.throwIfAborted()
    video.srcObject = stream
    await video.play()
    return await watch(video, detector, signal)
  } finally {
    for (const track of stream.getTracks()) {
      track.stop()
    }
  }
}

async function watch(video, detector, signal) {
  signal.throwIfAborted()
  const codes = await detector.detect(video)
  const link = codes.find(({ rawValue }) => LINK_PATTERN.test(rawValue))
  if (link !== undefined) {
    return link.rawValue
  }
  await new Promise((resolve) => setTimeout(resolve, LOOK_INTERVAL_MS))
  return watch(video, detector, signal)
}
