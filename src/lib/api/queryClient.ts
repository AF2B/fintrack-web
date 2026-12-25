import { QueryClient } from '@tanstack/react-query'

import { ApiError, InvalidResponseError } from './client'
import { DecodeError } from './decode'

const MAX_RETRIES = 2
const FIRST_SERVER_ERROR = 500
const STALE_TIME_MS = 30_000

/** Builds the cache of server data. */
export function createQueryClient(): QueryClient {
  return new QueryClient({
    defaultOptions: { queries: { staleTime: STALE_TIME_MS, retry: shouldRetry } },
  })
}

/** Repeats only what may work next time: a 4xx or an invalid body never does. */
function shouldRetry(failures: number, error: Error): boolean {
  if (failures >= MAX_RETRIES || isWrongFormat(error)) {
    return false
  }
  // Anything else is a network failure.
  return !(error instanceof ApiError) || error.status >= FIRST_SERVER_ERROR
}

function isWrongFormat(error: Error): boolean {
  return error instanceof InvalidResponseError || error instanceof DecodeError
}
