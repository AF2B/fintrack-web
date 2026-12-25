import { fetchSession, type Session } from '../lib/api/session'
import { type Remote, useRemote } from './useRemote'

/** Loads who is signed in. */
export function useSession(): Remote<Session> {
  return useRemote(['session'], fetchSession)
}
