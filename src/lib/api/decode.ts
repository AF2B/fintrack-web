/** Object read from the server, with fields still unknown. */
export type Json = Readonly<Record<string, unknown>>

/** Value of the server that is not what the site expects. */
export class DecodeError extends Error {
  override readonly name = 'DecodeError'

  constructor(field: string, expected: string) {
    super(`${field}: expected ${expected}`)
  }
}

/** Tells whether a value read from the server is a plain object. */
export function isRecord(value: unknown): value is Json {
  return typeof value === 'object' && value !== null && !Array.isArray(value)
}

/** Reads an object. */
export function record(value: unknown, name: string): Json {
  if (!isRecord(value)) {
    throw new DecodeError(name, 'an object')
  }
  return value
}

/** Reads a list, item by item. */
export function list<T>(value: unknown, name: string, item: (value: unknown) => T): readonly T[] {
  if (!Array.isArray(value)) {
    throw new DecodeError(name, 'a list')
  }
  return value.map((entry: unknown) => item(entry))
}

/** Reads a text field. */
export function text(source: Json, name: string): string {
  const value = source[name]
  if (typeof value !== 'string') {
    throw new DecodeError(name, 'a text')
  }
  return value
}

/** Reads a whole number: cents, a count or basis points. */
export function whole(source: Json, name: string): number {
  const value = source[name]
  if (typeof value !== 'number' || !Number.isSafeInteger(value)) {
    throw new DecodeError(name, 'a whole number')
  }
  return value
}

/** Reads a yes or no. */
export function flag(source: Json, name: string): boolean {
  const value = source[name]
  if (typeof value !== 'boolean') {
    throw new DecodeError(name, 'a boolean')
  }
  return value
}

/** Reads one of a closed set of codes. */
export function oneOf<T extends string>(source: Json, name: string, codes: readonly T[]): T {
  const value = text(source, name)
  const code = codes.find((candidate) => candidate === value)
  if (code === undefined) {
    throw new DecodeError(name, codes.join(' or '))
  }
  return code
}

/** Reads a field that may be missing or null. */
export function optional<T>(
  source: Json,
  name: string,
  read: (source: Json, name: string) => T,
): T | undefined {
  return source[name] === undefined || source[name] === null ? undefined : read(source, name)
}
