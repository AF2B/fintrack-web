/* global SITE */

// Keeps the files of the site in the browser, so that it opens without a network. What the
// services say never comes here: it belongs to a person.

const PAGE = '/'
const PREFIX = 'site-'
const KEPT = `${PREFIX}${SITE.version}`
const FILES = new Set(SITE.files)

// The gateway and the login are not the site.
const ELSEWHERE = /^\/(api|oauth2)\//

const keepSite = async () => {
  const kept = await caches.open(KEPT)
  await kept.addAll([PAGE, ...FILES])
}

const forgetOldSites = async () => {
  const names = await caches.keys()
  const old = names.filter((name) => name.startsWith(PREFIX) && name !== KEPT)
  await Promise.all(old.map((name) => caches.delete(name)))
}

const keptOf = async (address) => {
  const kept = await caches.open(KEPT)
  return kept.match(address, { ignoreVary: true })
}

// The network comes first: it has the newest version, and the login when it is needed.
const openPage = async (request) => {
  try {
    return await fetch(request)
  } catch (error) {
    const page = await keptOf(PAGE)
    if (page === undefined) {
      throw error
    }
    return page
  }
}

// The name of a file changes with what it has, or the version of the site does.
const openFile = async (request, address) => (await keptOf(address)) ?? fetch(request)

// A new version waits for the pages of the old one to close: they still need its files.
self.addEventListener('install', (event) => event.waitUntil(keepSite()))

self.addEventListener('activate', (event) => event.waitUntil(forgetOldSites()))

self.addEventListener('fetch', (event) => {
  const { request } = event
  const { origin, pathname } = new URL(request.url)
  if (origin !== self.location.origin || ELSEWHERE.test(pathname)) {
    return
  }
  if (request.mode === 'navigate') {
    event.respondWith(openPage(request))
  } else if (FILES.has(pathname)) {
    event.respondWith(openFile(request, pathname))
  }
})
