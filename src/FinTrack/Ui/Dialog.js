/** What had the focus when each window opened, and what takes it if that is gone. */
const openers = new WeakMap()

export const openImpl = (dialog) => () => {
  const opener = document.activeElement
  openers.set(dialog, { opener, heir: opener?.closest('dialog, section') })
  // A file field sends the same event when nothing is chosen, and that one is not about
  // the window. The browser never closes it by itself: the page does.
  dialog.addEventListener(
    'cancel',
    (event) => {
      if (event.target === dialog) {
        event.preventDefault()
      } else {
        event.stopPropagation()
      }
    },
    { capture: true },
  )
  dialog.showModal()
}

export const closeImpl = (dialog) => () => {
  dialog.close()
  const { opener, heir } = openers.get(dialog) ?? {}
  if (opener !== undefined && !opener.isConnected) {
    heir?.focus({ preventScroll: true })
  }
}

export const focusOnImpl = (id) => () => {
  document.getElementById(id)?.focus()
}
