import { getJson } from './client'
import { flag, optional, record, text } from './decode'

/** Who is using the site. */
export type Session = {
  /** Empty in an installation that serves a single person. */
  readonly email: string
  /** What this person changes, others in the family see. */
  readonly shared: boolean
}

/** Reads who is signed in. */
export async function fetchSession(signal: AbortSignal): Promise<Session> {
  const source = record(await getJson('/session', signal), 'session')
  return { email: text(source, 'email'), shared: optional(source, 'shared', flag) ?? false }
}
