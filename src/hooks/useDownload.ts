import { useMutation } from '@tanstack/react-query'

import { getFile } from '../lib/api/client'
import { saveFile } from '../lib/saveFile'
import { type Failure, toFailure } from './useRemote'

/** File that a person can save, and how the last attempt went. */
export type Download = {
  readonly run: () => void
  readonly isRunning: boolean
  readonly failure: Failure | undefined
}

/**
 * Prepares a file to save.
 *
 * @param path - address of the file in the gateway
 * @param name - name that the browser suggests
 */
export function useDownload(path: string, name: string): Download {
  const mutation = useMutation({
    mutationFn: async () => saveFile(await getFile(path), name),
  })
  return {
    run: () => mutation.mutate(),
    isRunning: mutation.isPending,
    failure: mutation.error === null ? undefined : toFailure(mutation.error),
  }
}
