import '@testing-library/jest-dom/vitest'
import { cleanup } from '@testing-library/react'
import { afterEach } from 'vitest'

// jsdom has no scrolling, and the router scrolls to the top on navigation.
window.scrollTo = () => undefined

// jsdom knows the dialog element, but not how to open it.
HTMLDialogElement.prototype.showModal = function showModal() {
  this.open = true
}
HTMLDialogElement.prototype.close = function close() {
  this.open = false
}

// jsdom has no address for a file in memory.
URL.createObjectURL = () => 'blob:file'
URL.revokeObjectURL = () => undefined

afterEach(cleanup)
