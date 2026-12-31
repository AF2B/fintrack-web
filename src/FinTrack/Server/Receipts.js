const MAX_SIDE = 1600
const JPEG_TYPE = 'image/jpeg'
const JPEG_QUALITY = 0.8

export const shrinkImpl = (file) => async () => {
  if (!file.type.startsWith('image/')) {
    return file
  }
  try {
    return await redraw(await createImageBitmap(file))
  } catch {
    return file // the services tell whether it is a format that they accept
  }
}

const redraw = async (picture) => {
  const scale = Math.min(1, MAX_SIDE / Math.max(picture.width, picture.height))
  const canvas = new OffscreenCanvas(
    Math.max(1, Math.round(picture.width * scale)),
    Math.max(1, Math.round(picture.height * scale)),
  )
  const context = canvas.getContext('2d')
  context.fillStyle = 'white' // a JPEG has no transparency
  context.fillRect(0, 0, canvas.width, canvas.height)
  context.drawImage(picture, 0, 0, canvas.width, canvas.height)
  picture.close()
  return canvas.convertToBlob({ type: JPEG_TYPE, quality: JPEG_QUALITY })
}
