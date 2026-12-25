import { createContext, type ReactNode, useContext } from 'react'

import { REMOTE_TEXTS } from '../../constants/remote'
import type { Remote } from '../../hooks/useRemote'
import { FailureNote } from './FailureNote'

/** Tells what is inside that the failed refresh is already on the screen. */
const IsFailureShown = createContext(false)

/**
 * Shows a value of the server in every situation of the request. A failed refresh
 * keeps the value on the screen, with what a person was doing there.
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
  const isFailureShown = useContext(IsFailureShown)
  switch (remote.status) {
    case 'loading':
      return <output>{REMOTE_TEXTS.loading}</output>
    case 'error':
      return <FailureNote failure={remote.failure} retry={remote.retry} />
    case 'success':
      return (
        <IsFailureShown.Provider value={isFailureShown || remote.failedRefresh !== undefined}>
          {remote.failedRefresh !== undefined && !isFailureShown && (
            <FailureNote {...remote.failedRefresh} />
          )}
          {children(remote.data)}
        </IsFailureShown.Provider>
      )
    default:
      return remote satisfies never
  }
}
