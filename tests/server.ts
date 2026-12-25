import { vi } from 'vitest'

type Answer = Response | unknown

/** Request that the site sent, as a test reads it. */
export type SentRequest = {
  readonly method: string
  readonly path: string
  readonly body: unknown
  readonly key?: string | undefined
}

/**
 * Replaces the server.
 *
 * @param answers - body, or whole response, of each `METHOD /path`; a function
 *   answers with what is true at that moment
 * @returns every request sent so far
 */
export function stubServer(answers: Readonly<Record<string, Answer | (() => Answer)>>) {
  const sent: SentRequest[] = []
  const known: Readonly<Record<string, Answer | (() => Answer)>> = {
    'GET /session': { email: '' },
    'GET /accounts': [],
    ...answers,
  }
  vi.stubGlobal(
    'fetch',
    vi.fn<typeof fetch>((input, init) => {
      const path = String(input).replace(/^\/api/, '')
      const method = init?.method ?? 'GET'
      const key = new Headers(init?.headers).get('Idempotency-Key') ?? undefined
      sent.push({ method, path, body: readBody(init?.body), key })
      const answer = known[`${method} ${path}`] ?? problem(404, 'not_found')
      const value: unknown = typeof answer === 'function' ? (answer as () => Answer)() : answer
      return Promise.resolve(value instanceof Response ? value.clone() : Response.json(value))
    }),
  )
  return sent
}

/** Answer of a refused request. */
export function problem(
  status: number,
  code: string,
  fields?: readonly string[],
  lines?: readonly object[],
): Response {
  return Response.json({ code, fields, lines }, { status, headers: { 'X-Request-ID': REQUEST_ID } })
}

/** Identifier that every refused request carries in the tests. */
export const REQUEST_ID = '01a2a7c3-347e-7a42-9fc8-8a14e124e088'

function readBody(body: BodyInit | null | undefined): unknown {
  return typeof body === 'string' ? (JSON.parse(body) as unknown) : (body ?? undefined)
}
