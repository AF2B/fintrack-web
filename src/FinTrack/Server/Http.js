const JSON_TYPE = 'application/json'
const REQUEST_ID_HEADER = 'X-Request-ID'
const REQUEST_KEY_HEADER = 'Idempotency-Key'
const FILES_FIELD = 'files'

export const noBody = { content: undefined, files: [], headers: {} }

export const jsonBody = (value) => ({
  content: JSON.stringify(value),
  files: [],
  headers: { 'Content-Type': JSON_TYPE },
})

export const fileBody = (file) => ({ content: file, files: [file], headers: {} })

export const filesBody = (files) => {
  const form = new FormData()
  for (const file of files) {
    form.append(FILES_FIELD, file)
  }
  return { content: form, files, headers: {} }
}

export const onceImpl = (key) => (payload) => ({
  ...payload,
  headers: { ...payload.headers, [REQUEST_KEY_HEADER]: key },
})

export const queryImpl = (pairs) => new URLSearchParams(pairs).toString()

export const saveImpl = (file) => (name) => () => {
  const address = URL.createObjectURL(file)
  const link = document.createElement('a')
  link.href = address
  link.download = name
  link.click()
  URL.revokeObjectURL(address)
}

// The returned effect cancels the request, and then nothing is reported anymore.
export const exchangeImpl = (outcomes) => (order) => (payload) => (finish) => () => {
  const closing = new AbortController()
  const report = (outcome) => {
    if (!closing.signal.aborted) {
      finish(outcome)()
    }
  }
  exchange(outcomes, order, payload, closing.signal).then(report, () =>
    report(outcomes.unreachable),
  )
  return () => closing.abort()
}

const exchange = async (outcomes, { method, address, wantsFile }, payload, signal) => {
  if (!(await areReadable(payload.files))) {
    return outcomes.changedFile
  }
  const response = await fetch(address, {
    method,
    body: payload.content,
    headers: payload.headers,
    signal,
  })
  const isFile = wantsFile && response.ok
  return outcomes.answered({
    status: response.status,
    requestId: response.headers.get(REQUEST_ID_HEADER),
    text: isFile ? '' : await response.text(),
    file: isFile ? await response.blob() : new Blob(),
  })
}

// The browser refuses to read a file that changed after a person chose it, and the
// request would fail as if there were no network.
const areReadable = async (files) => {
  try {
    await Promise.all(files.map((file) => file.slice(0, 1).arrayBuffer()))
    return true
  } catch {
    return false
  }
}
