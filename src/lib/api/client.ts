import { isRecord, type Json } from './decode'

const BASE_PATH = '/api'
const JSON_TYPE = 'application/json'
const REQUEST_ID_HEADER = 'X-Request-ID'
const REQUEST_KEY_HEADER = 'Idempotency-Key'
const NO_CONTENT = 204

/** Code of a refusal that comes from a proxy, which knows no codes. */
const PROXY_CODES: Readonly<Record<number, string>> = {
  401: 'unauthenticated',
  413: 'too_large',
  502: 'service_unavailable',
  504: 'service_unavailable',
}

/** What the server says about a request it refused, in the RFC 9457 format. */
type Problem = {
  /** Stable code of the error, such as `month_closed`. */
  readonly code: string | undefined
  /** Names of the invalid fields. */
  readonly fields: readonly string[]
  /** Places of a file that have something wrong. */
  readonly lines: readonly FileLine[]
}

/** Place of a file that was refused. The server never repeats what is there. */
export type FileLine = {
  /** Name of the file, or of the sheet inside it. */
  readonly source: string
  readonly line: number
  readonly column: string
}

/** Error answered by the server. */
export class ApiError extends Error {
  override readonly name = 'ApiError'
  readonly status: number
  /** Identifier that finds the request in the server logs. */
  readonly requestId: string | undefined
  readonly code: string | undefined
  readonly fields: readonly string[]
  readonly lines: readonly FileLine[]

  constructor(status: number, requestId: string | undefined, problem: Problem) {
    super(`the server answered ${status}`)
    this.status = status
    this.requestId = requestId
    this.code = problem.code
    this.fields = problem.fields
    this.lines = problem.lines
  }
}

/** File that changed after a person chose it: the browser refuses to read it. */
export class ChangedFileError extends Error {
  override readonly name = 'ChangedFileError'
}

/** Answer that does not have the agreed format. */
export class InvalidResponseError extends Error {
  override readonly name = 'InvalidResponseError'
}

/**
 * Reads a JSON resource.
 *
 * @param path - address after `/api`, such as `/categories`
 * @param signal - cancels the request
 * @returns the body, still not validated: the caller turns it into a type
 * @throws {@link ApiError} when the status is not a success
 * @throws {@link InvalidResponseError} when the body is not JSON
 */
export async function getJson(path: string, signal: AbortSignal): Promise<unknown> {
  return readJson(path, await request(path, { signal }))
}

/**
 * Sends a change.
 *
 * @param method - what to do with the resource
 * @param path - address after `/api`
 * @param body - value to send as JSON; a `FormData` or a file goes as it is
 * @param key - names the request: the server creates once what is sent twice
 * @returns the answer, or `undefined` when the server has nothing to say
 * @throws {@link ApiError} when the status is not a success
 * @throws {@link ChangedFileError} when a file is not the chosen one anymore
 */
export async function sendJson(
  method: 'POST' | 'PUT' | 'DELETE',
  path: string,
  body?: unknown,
  key?: string,
): Promise<unknown> {
  await checkFiles(body)
  const { headers, ...encoded } = encode(body)
  const response = await request(path, {
    method,
    ...encoded,
    headers: { ...headers, ...(key !== undefined && { [REQUEST_KEY_HEADER]: key }) },
  })
  return response.status === NO_CONTENT || isEmpty(response) ? undefined : readJson(path, response)
}

/**
 * Reads a file, to be saved by the browser.
 *
 * @param path - address after `/api`
 * @throws {@link ApiError} when the status is not a success
 */
export async function getFile(path: string): Promise<Blob> {
  return (await request(path, {})).blob()
}

/** Tells a file that cannot be read from a server that does not answer. */
async function checkFiles(body: unknown): Promise<void> {
  const values = body instanceof FormData ? [...body.values()] : [body]
  try {
    await Promise.all(
      values.filter((value) => value instanceof Blob).map((file) => file.slice(0, 1).arrayBuffer()),
    )
  } catch (error) {
    throw new ChangedFileError('a file cannot be read', { cause: error })
  }
}

function encode(body: unknown): { body?: BodyInit; headers?: Record<string, string> } {
  if (body === undefined) {
    return {}
  }
  if (body instanceof FormData || body instanceof Blob) {
    return { body }
  }
  return { body: JSON.stringify(body), headers: { 'Content-Type': JSON_TYPE } }
}

async function request(path: string, init: RequestInit): Promise<Response> {
  const response = await fetch(`${BASE_PATH}${path}`, init)
  if (!response.ok) {
    throw new ApiError(
      response.status,
      response.headers.get(REQUEST_ID_HEADER) ?? undefined,
      await readProblem(response),
    )
  }
  return response
}

function isEmpty(response: Response): boolean {
  return response.headers.get('Content-Type')?.includes(JSON_TYPE) !== true
}

async function readJson(path: string, response: Response): Promise<unknown> {
  try {
    return await response.json()
  } catch (error) {
    if (error instanceof SyntaxError) {
      throw new InvalidResponseError(`${path}: the body is not JSON`, { cause: error })
    }
    throw error
  }
}

/** Reads why a request was refused. A proxy may answer without a reason. */
async function readProblem(response: Response): Promise<Problem> {
  const body: unknown = await response.json().catch(() => undefined)
  if (!isRecord(body)) {
    return { code: PROXY_CODES[response.status], fields: [], lines: [] }
  }
  return {
    code: typeof body['code'] === 'string' ? body['code'] : undefined,
    fields: Array.isArray(body['fields']) ? body['fields'].map(String) : [],
    lines: Array.isArray(body['lines']) ? body['lines'].filter(isRecord).map(toFileLine) : [],
  }
}

function toFileLine(line: Json): FileLine {
  return {
    source: String(line['file'] ?? line['sheet'] ?? ''),
    line: Number(line['line'] ?? 0),
    column: String(line['column'] ?? ''),
  }
}
