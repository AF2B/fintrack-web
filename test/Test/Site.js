import { fireEvent, queryAllByRole, waitFor } from '@testing-library/dom'
import { computeAccessibleName } from 'dom-accessibility-api'
import { JSDOM } from 'jsdom'

const WAIT_MS = 2000
const NO_CONTENT = 204
const REQUEST_ID = '01a2a7c3-347e-7a42-9fc8-8a14e124e088'

const { window: browser } = new JSDOM('<!doctype html><html><body></body></html>', {
  url: 'http://localhost/',
  pretendToBeVisual: true,
})

// What Node has too, but the site must take from the browser.
const FROM_BROWSER = new Set([
  'Event',
  'EventTarget',
  'File',
  'FileReader',
  'Blob',
  'FormData',
  'navigator',
  'localStorage',
])
for (const name of Object.getOwnPropertyNames(browser)) {
  if (!(name in globalThis) || FROM_BROWSER.has(name)) {
    Object.defineProperty(globalThis, name, {
      get: () => browser[name],
      set: (value) => {
        browser[name] = value
      },
      configurable: true,
    })
  }
}
browser.scrollTo = () => undefined

// jsdom knows the dialog element, but not how to open it. As in a browser, closing gives
// the focus back, unless the dialog has already left the page.
const openers = new WeakMap()
browser.HTMLDialogElement.prototype.showModal = function showModal() {
  openers.set(this, document.activeElement)
  this.open = true
}
browser.HTMLDialogElement.prototype.close = function close() {
  this.open = false
  if (this.isConnected) {
    openers.get(this)?.focus()
  }
}

// jsdom has no address for a file in memory, and no downloads.
const saved = []
browser.URL.createObjectURL = () => 'blob:file'
browser.URL.revokeObjectURL = () => undefined
globalThis.URL.createObjectURL = browser.URL.createObjectURL
globalThis.URL.revokeObjectURL = browser.URL.revokeObjectURL
const follow = browser.HTMLAnchorElement.prototype.click
browser.HTMLAnchorElement.prototype.click = function click() {
  if (this.download) {
    saved.push(this.download)
  } else {
    follow.call(this)
  }
}

export const savedFiles = () => [...saved]

/** Replaces the services: each request has its answers, and the last one stays. */
export const startServer = (answers) => () => {
  const server = { answers: new Map(), sent: [], isReachable: true }
  answerImpl(server)(answers)()
  saved.length = 0
  globalThis.fetch = async (address, { method, body, headers }) => {
    if (!server.isReachable) {
      throw new TypeError('Failed to fetch')
    }
    const path = address.replace(/^\/api/, '')
    server.sent.push({
      method,
      path,
      body: describeBody(body),
      key: headers['Idempotency-Key'] ?? '',
    })
    const known = server.answers.get(`${method} ${path}`) ?? [{ status: 404, body: null }]
    return toResponse(known.length > 1 ? known.shift() : known[0])
  }
  return server
}

export const answerImpl = (server) => (answers) => () => {
  for (const { value0: request, value1: answer } of answers) {
    server.answers.set(request, [...answer])
  }
}

const toResponse = ({ status, body }) =>
  new Response(status === NO_CONTENT ? null : JSON.stringify(body), {
    status,
    headers: { 'X-Request-ID': REQUEST_ID },
  })

const describeBody = (body) => {
  if (body instanceof browser.FormData) {
    return body.getAll('files').map(({ name }) => name)
  }
  if (body instanceof browser.File) {
    return body.name
  }
  return typeof body === 'string' ? JSON.parse(body) : null
}

export const sentImpl = (server) => () => [...server.sent]

export const goTo = (address) => () => browser.history.replaceState(null, '', address)

export const clearPage = () => document.body.replaceChildren()

export const cutNetwork = (server) => () => {
  server.isReachable = false
}

export const restoreNetwork = (server) => () => {
  server.isReachable = true
}

const { setItem } = browser.Storage.prototype

export const fillStorage = () => {
  browser.Storage.prototype.setItem = () => {
    throw new browser.DOMException('full', 'QuotaExceededError')
  }
}

export const forgetBrowser = () => {
  browser.Storage.prototype.setItem = setItem
  browser.localStorage.clear()
}

export const pageTitle = () => document.title

const normalized = (text) => text.replace(/\s+/g, ' ').trim()

/** The elements of a kind with a name: the exact one or, without it, the ones that have it inside. */
const matches = (steps) => {
  let places = [document.body]
  for (const { role, name } of steps) {
    const all = places.flatMap((place) => candidates(place, role))
    const named = all.map((element) => ({ element, called: nameOf(element, role) }))
    const exact = named.filter(({ called }) => called === name)
    places = (exact.length > 0 ? exact : named.filter(({ called }) => called.includes(name))).map(
      ({ element }) => element,
    )
  }
  return places
}

const candidates = (place, role) => {
  switch (role) {
    case 'field':
      return [...place.querySelectorAll('input, select, textarea')]
    case 'text':
      return [...place.querySelectorAll('*')].filter((element) =>
        [...element.childNodes].some(
          ({ nodeType, data }) => nodeType === Node.TEXT_NODE && data !== '',
        ),
      )
    default:
      return queryAllByRole(place, role)
  }
}

const nameOf = (element, role) =>
  ['text', 'row', 'alert'].includes(role)
    ? contentsOf(element)
    : normalized(computeAccessibleName(element))

// The cells of a row have nothing between them, as a person has.
const contentsOf = (element) =>
  normalized(
    element instanceof browser.HTMLTableRowElement
      ? [...element.cells].map(({ textContent }) => textContent).join(' ')
      : element.textContent,
  )

const describeAll = (steps) => steps.map(({ role, name }) => `${role} "${name}"`).join(' in it, ')

const expectation = (steps, message) =>
  new Error(`${describeAll(steps)}: ${message}\n${normalized(document.body.textContent)}`)

const waiting = (check) => () => waitFor(check, { timeout: WAIT_MS, onTimeout: (error) => error })

export const findImpl = (steps) =>
  waiting(() => {
    const found = matches(steps)
    if (found.length !== 1) {
      throw expectation(steps, `found ${found.length}, not 1`)
    }
    return found[0]
  })

export const goneImpl = (steps) =>
  waiting(() => {
    if (matches(steps).length > 0) {
      throw expectation(steps, 'is still there')
    }
  })

export const namesImpl = (steps) => () =>
  matches(steps).map((element) => nameOf(element, steps.at(-1).role))

export const contentsImpl = (element) => () => contentsOf(element)

export const eventuallyImpl = (message) => (condition) =>
  waiting(() => {
    if (!condition()) {
      throw new Error(`expected: ${message}`)
    }
  })

export const clickImpl = (element) => () => {
  element.focus()
  element.click()
}

export const writeImpl = (text) => (element) => () => {
  element.focus()
  fireEvent.input(element, { target: { value: text } })
  fireEvent.change(element)
  element.blur()
}

export const chooseImpl = (label) => (element) => () => {
  const option = [...element.options].find(({ text }) => normalized(text).includes(label))
  if (option === undefined) {
    throw new Error(`no option "${label}" in: ${[...element.options].map(({ text }) => text)}`)
  }
  element.focus()
  fireEvent.input(element, { target: { value: option.value } })
  fireEvent.change(element)
}

export const attachImpl = (names) => (element) => () =>
  putFiles(
    element,
    names.map((name) => new browser.File(['content'], name)),
  )

// What a browser does: it refuses to read a file that is not the chosen one anymore.
export const attachChangedImpl = (name) => (element) => () => {
  const file = new browser.File(['content'], name)
  file.slice = () => ({ arrayBuffer: () => Promise.reject(new Error('changed')) })
  putFiles(element, [file])
}

// The browser tells the field, and the event goes up to the window.
export const giveUpImpl = (element) => () =>
  element.dispatchEvent(new browser.Event('cancel', { bubbles: true }))

const putFiles = (element, files) => {
  Object.defineProperty(element, 'files', { value: files, configurable: true })
  fireEvent.input(element)
  fireEvent.change(element)
}

export const attributeImpl = (name) => (element) => () => element.getAttribute(name) ?? ''

export const valueImpl = (element) => () => element.value

export const chosenImpl = (element) => () => normalized(element.selectedOptions[0]?.text ?? '')

export const checkedImpl = (element) => () => element.checked

export const disabledImpl = (element) => () => element.disabled

export const invalidImpl = (element) => () =>
  element.getAttribute('aria-invalid') === 'true' || !element.checkValidity()

export const focusedImpl = (element) => () => document.activeElement === element

export const comeBack = () => browser.dispatchEvent(new browser.Event('visibilitychange'))

const PASSING_MINUTE_MS = 60000
const clock = Date.now

/** Makes the site believe that a minute has passed. */
export const passAMinute = () => {
  Date.now = () => clock() + PASSING_MINUTE_MS
}

export const resetClock = () => {
  Date.now = clock
}

/** A camera that sees each code in its turn, and then nothing. */
export const showCodes = (codes) => () => {
  let closings = 0
  const sights = codes.map((code) => (code === '' ? [] : [{ rawValue: code }]))
  const stop = () => {
    closings += 1
  }
  browser.BarcodeDetector = class {
    detect = async () => sights.shift() ?? []
  }
  globalThis.BarcodeDetector = browser.BarcodeDetector
  Object.defineProperty(browser.navigator, 'mediaDevices', {
    value: { getUserMedia: async () => ({ getTracks: () => [{ stop }] }) },
    configurable: true,
  })
  browser.HTMLMediaElement.prototype.play = async () => undefined
  return { closings: () => closings }
}
