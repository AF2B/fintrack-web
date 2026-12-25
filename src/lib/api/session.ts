import { getJson } from './client'
import { record, text } from './decode'

/** Who is using the site. */
export type Session = {
  /** Empty in an installation that serves a single person. */
  readonly email: string
}

/** Reads who is signed in. */
export async function fetchSession(signal: AbortSignal): Promise<Session> {
  return { email: text(record(await getJson('/session', signal), 'session'), 'email') }
}
