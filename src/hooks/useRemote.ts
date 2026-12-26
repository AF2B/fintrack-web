import { keepPreviousData, useQuery, useQueryClient } from '@tanstack/react-query'

import { ERROR_TEXTS, REMOTE_TEXTS } from '../constants/remote'
import { ApiError, ChangedFileError, type FileLine } from '../lib/api/client'

/** Something that went wrong, ready to be read by a person. */
export type Failure = {
  readonly message: string
  /** Stable code of the refusal. Missing when there was no answer. */
  readonly code: string | undefined
  readonly requestId: string | undefined
  /** Names of the fields that the server refused. */
  readonly fields: readonly string[]
  /** Places of a file that the server refused. */
  readonly lines: readonly FileLine[]
}

/** A request that failed, and how to repeat it. */
export type FailedLoad = { readonly failure: Failure; readonly retry: () => void }

/** What a page knows about a value of the server at one moment. */
export type Remote<T> =
  | { readonly status: 'loading' }
  | ({ readonly status: 'error' } & FailedLoad)
  | {
      readonly status: 'success'
      readonly data: T
      /** Why `data` may be old: it was here, and the last refresh failed. */
      readonly failedRefresh: FailedLoad | undefined
    }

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
  const client = useQueryClient()
  const query = useQuery({
    queryKey: key,
    queryFn: ({ signal }) => load(signal),
    ...(whileLoading === 'previous' && { placeholderData: keepPreviousData }),
  })

  // One click repeats everything that failed: the cause is usually the same.
  const retry = () =>
    void client.refetchQueries({ type: 'active', predicate: ({ state }) => state.error !== null })
  const failed = query.error === null ? undefined : { failure: toFailure(query.error), retry }
  if (query.data !== undefined) {
    return { status: 'success', data: query.data, failedRefresh: failed }
  }
  return failed === undefined ? { status: 'loading' } : { status: 'error', ...failed }
}

/** Explains an error to a person. */
export function toFailure(error: Error): Failure {
  if (!(error instanceof ApiError)) {
    const message =
      error instanceof ChangedFileError ? REMOTE_TEXTS.changedFile : REMOTE_TEXTS.unknownError
    return { message, code: undefined, requestId: undefined, fields: [], lines: [] }
  }
  return {
    message:
      error.lines.length > 0
        ? REMOTE_TEXTS.refusedFile
        : (ERROR_TEXTS[error.code ?? ''] ?? REMOTE_TEXTS.unknownError),
    code: error.code,
    requestId: error.requestId,
    fields: error.fields,
    lines: error.lines,
  }
}
