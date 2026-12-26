import { getJson } from './client'
import { oneOf, optional, record, text } from './decode'
import { type Direction, DIRECTIONS } from './transactions'

/** What an entry probably is, told by its description. */
export type Suggestion = { readonly category: string; readonly direction: Direction }

/**
 * Asks what an entry probably is.
 *
 * @returns nothing when nobody can tell
 */
export async function fetchSuggestion(
  description: string,
  signal: AbortSignal,
): Promise<Suggestion | undefined> {
  const query = new URLSearchParams({ description })
  const source = record(await getJson(`/categories/suggestion?${query}`, signal), 'suggestion')
  const category = optional(source, 'category', text)
  const direction = optional(source, 'direction', (from, name) => oneOf(from, name, DIRECTIONS))
  return category === undefined || direction === undefined ? undefined : { category, direction }
}
