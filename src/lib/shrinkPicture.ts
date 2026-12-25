/** Side that keeps the small print of a receipt readable. */
const MAX_SIDE = 1600
const JPEG_TYPE = 'image/jpeg'
const JPEG_QUALITY = 0.8

/**
 * Makes a picture small enough to be kept: the camera of a phone takes several
 * megabytes. It also leaves out where the picture was taken.
 *
 * @param file - any file; what is not a picture stays as it is
 * @returns the smaller picture, or the same file when the browser cannot read it
 */
export async function shrinkPicture(file: File): Promise<Blob> {
  if (!file.type.startsWith('image/')) {
    return file
  }
  try {
    return await redraw(await createImageBitmap(file))
  } catch {
    return file // the server tells whether it is a format that it accepts
  }
}

async function redraw(picture: ImageBitmap): Promise<Blob> {
  const scale = Math.min(1, MAX_SIDE / Math.max(picture.width, picture.height))
  const canvas = new OffscreenCanvas(
    Math.max(1, Math.round(picture.width * scale)),
    Math.max(1, Math.round(picture.height * scale)),
  )
  const context = canvas.getContext('2d')
  if (context === null) {
    throw new Error('the browser cannot draw')
  }
  context.fillStyle = 'white' // a JPEG has no transparency
  context.fillRect(0, 0, canvas.width, canvas.height)
  context.drawImage(picture, 0, 0, canvas.width, canvas.height)
  picture.close()
  return canvas.convertToBlob({ type: JPEG_TYPE, quality: JPEG_QUALITY })
}
