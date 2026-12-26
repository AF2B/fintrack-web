/** Time between two looks at the image: short for a person, light for a phone. */
const LOOK_INTERVAL_MS = 200
/** A coupon may have other codes, such as the one of a payment. */
const LINK_PATTERN = /^https?:\/\//i

/** Reader of codes that some browsers have. TypeScript does not know it yet. */
type Detector = {
  readonly detect: (image: HTMLVideoElement) => Promise<readonly { readonly rawValue: string }[]>
}

declare global {
  interface Window {
    BarcodeDetector?: new (options: { readonly formats: readonly string[] }) => Detector
  }
}

/** Tells whether the browser reads codes, and may use the camera on this address. */
export function canReadCodes(): boolean {
  return window.BarcodeDetector !== undefined && 'mediaDevices' in navigator
}

/**
 * Looks through the camera until it sees a QR code with a link.
 *
 * @param video - shows the person what the camera sees
 * @param signal - closes the camera
 * @returns the link
 */
export async function findLink(video: HTMLVideoElement, signal: AbortSignal): Promise<string> {
  if (window.BarcodeDetector === undefined) {
    throw new Error('the browser does not read codes')
  }
  const detector = new window.BarcodeDetector({ formats: ['qr_code'] })
  const stream = await navigator.mediaDevices.getUserMedia({
    video: { facingMode: 'environment' },
  })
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

async function watch(
  video: HTMLVideoElement,
  detector: Detector,
  signal: AbortSignal,
): Promise<string> {
  signal.throwIfAborted()
  const codes = await detector.detect(video)
  const link = codes.find(({ rawValue }) => LINK_PATTERN.test(rawValue))
  if (link !== undefined) {
    return link.rawValue
  }
  await new Promise((resolve) => setTimeout(resolve, LOOK_INTERVAL_MS))
  return watch(video, detector, signal)
}
