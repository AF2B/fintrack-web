import '@testing-library/jest-dom/vitest'
import { cleanup, configure } from '@testing-library/react'
import { afterEach } from 'vitest'

// The first page of a test file loads its code on demand, which takes more than the
// usual second on a busy machine. A test that passes waits no longer than before.
configure({ asyncUtilTimeout: 5_000 })

// jsdom has no scrolling, and the router scrolls to the top on navigation.
window.scrollTo = () => undefined

// jsdom knows the dialog element, but not how to open it. As in a browser, closing
// gives the focus back, unless the dialog has already left the page.
const openers = new WeakMap<HTMLDialogElement, Element | null>()
HTMLDialogElement.prototype.showModal = function showModal() {
  openers.set(this, document.activeElement)
  this.open = true
}
HTMLDialogElement.prototype.close = function close() {
  this.open = false
  const opener = openers.get(this)
  if (this.isConnected && opener instanceof HTMLElement) {
    opener.focus()
  }
}

// jsdom has no address for a file in memory.
URL.createObjectURL = () => 'blob:file'
URL.revokeObjectURL = () => undefined

afterEach(cleanup)
