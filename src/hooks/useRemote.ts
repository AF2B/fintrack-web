import { keepPreviousData, useQuery } from '@tanstack/react-query'

import { ERROR_TEXTS, REMOTE_TEXTS } from '../constants/remote'
import { ApiError, type FileLine } from '../lib/api/client'

/** Something that went wrong, ready to be read by a person. */
export type Failure = {
  readonly message: string
  readonly requestId: string | undefined
  /** Names of the fields that the server refused. */
  readonly fields: readonly string[]
  /** Places of a file that the server refused. */
  readonly lines: readonly FileLine[]
}

/** What a page knows about a value of the server at one moment. */
export type Remote<T> =
  | { readonly status: 'loading' }
  | { readonly status: 'error'; readonly failure: Failure; readonly retry: () => void }
  | { readonly status: 'success'; readonly data: T }

/**
 * Loads a value of the server and keeps it up to date.
 *
 * @param key - identifies the value in the cache
 * @param load - reads it
 * @param whileLoading - what to show when the key changes: `previous` keeps the last
 *   value on the screen, so that a list being filtered does not blink
 */
export function useRemote<T>(
  key: readonly string[],
  load: (signal: AbortSignal) => Promise<T>,
  whileLoading: 'nothing' | 'previous' = 'nothing',
): Remote<T> {
  const query = useQuery({
    queryKey: key,
    queryFn: ({ signal }) => load(signal),
    ...(whileLoading === 'previous' && { placeholderData: keepPreviousData }),
  })

  switch (query.status) {
    case 'pending':
      return { status: 'loading' }
    case 'error':
      return {
        status: 'error',
        failure: toFailure(query.error),
        retry: () => void query.refetch(),
      }
    case 'success':
      return { status: 'success', data: query.data }
    default:
      return query satisfies never
  }
}

/** Explains an error to a person. */
export function toFailure(error: Error): Failure {
  if (!(error instanceof ApiError)) {
    return { message: REMOTE_TEXTS.unknownError, requestId: undefined, fields: [], lines: [] }
  }
  return {
    message:
      error.lines.length > 0
        ? REMOTE_TEXTS.refusedFile
        : (ERROR_TEXTS[error.code ?? ''] ?? REMOTE_TEXTS.unknownError),
    requestId: error.requestId,
    fields: error.fields,
    lines: error.lines,
  }
}
