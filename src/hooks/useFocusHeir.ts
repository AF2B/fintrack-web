import { type RefObject, useLayoutEffect } from 'react'

/**
 * Gives the focus to the panel, or to the window, around a button when both the button and the focus
 * are about to be lost, as when a line of a table is removed.
 *
 * @param place - element that holds the button and the window it opens
 */
export function useFocusHeir(place: RefObject<HTMLElement>): void {
  useLayoutEffect(() => {
    const element = place.current
    const panel = element?.closest<HTMLElement>('dialog, section')
    return () => {
      // A browser takes the focus away from a disabled button, so an open window
      // counts as having it.
      const hadFocus =
        element?.contains(document.activeElement) === true ||
        element?.querySelector('dialog[open]') != null
      if (hadFocus) {
        // After this change of the page: the panel may be leaving too. A person in the
        // middle of a long list stays there.
        queueMicrotask(() => panel?.focus({ preventScroll: true }))
      }
    }
  }, [place])
}
