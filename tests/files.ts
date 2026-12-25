import { vi } from 'vitest'

/**
 * Watches the files that the browser saves.
 *
 * @returns the names, in the order they were saved
 */
export function watchSavedFiles(): readonly string[] {
  const names: string[] = []
  vi.spyOn(HTMLAnchorElement.prototype, 'click').mockImplementation(function click(
    this: HTMLAnchorElement,
  ) {
    names.push(this.download)
  })
  return names
}
