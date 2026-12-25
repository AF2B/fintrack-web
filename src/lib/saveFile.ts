/**
 * Hands a file to the browser, which saves it.
 *
 * @param content - what the file has
 * @param name - name that the browser suggests
 */
export function saveFile(content: Blob, name: string): void {
  const address = URL.createObjectURL(content)
  const link = document.createElement('a')
  link.href = address
  link.download = name
  link.click()
  URL.revokeObjectURL(address)
}
