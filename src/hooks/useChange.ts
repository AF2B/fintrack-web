import { useMutation, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'

import { type Failure, toFailure } from './useRemote'

/** Change that a person can make, and how the last attempt went. */
export type Change<Input, Output = void> = {
  /** Sends the change, and calls `onDone` only when the server accepts it. */
  readonly run: (input: Input, onDone?: (output: Output) => void) => void
  readonly isRunning: boolean
  readonly failure: Failure | undefined
  /** Forgets the last failure. */
  readonly reset: () => void
}

/**
 * Prepares a change of the server data.
 *
 * Everything on the screen derives from the same entries, so an accepted change
 * reloads whatever is being shown. So does a failed one: it may have been recorded
 * before the answer got lost.
 *
 * @param send - sends the change
 */
export function useChange<Input, Output = void>(
  send: (input: Input) => Promise<Output>,
): Change<Input, Output> {
  const client = useQueryClient()
  const mutation = useMutation({
    mutationFn: send,
    onSuccess: () => client.invalidateQueries(),
    onError: () => void client.invalidateQueries(),
  })
  return {
    run: (input, onDone) =>
      mutation.mutate(input, onDone === undefined ? {} : { onSuccess: onDone }),
    isRunning: mutation.isPending,
    failure: mutation.error === null ? undefined : toFailure(mutation.error),
    reset: mutation.reset,
  }
}

/** Names a request for as long as a dialog is open: trying again creates only once. */
export function useRequestKey(): string {
  const [key] = useState(() => crypto.randomUUID())
  return key
}
