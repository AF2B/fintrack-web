import type { ReactNode } from 'react'

import { REMOTE_TEXTS } from '../../constants/remote'
import type { Remote } from '../../hooks/useRemote'
import { FailureNote } from './FailureNote'

/**
 * Shows a value of the server in every situation of the request.
 *
 * @param props.remote - the value, still loading or failed
 * @param props.children - draws the value once it is here
 */
export function Loaded<T>({
  remote,
  children,
}: {
  readonly remote: Remote<T>
  readonly children: (data: T) => ReactNode
}) {
  switch (remote.status) {
    case 'loading':
      return <output>{REMOTE_TEXTS.loading}</output>
    case 'error':
      return <FailureNote failure={remote.failure} retry={remote.retry} />
    case 'success':
      return children(remote.data)
    default:
      return remote satisfies never
  }
}
