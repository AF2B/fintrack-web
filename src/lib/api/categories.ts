import { getJson, sendJson } from './client'
import { flag, list, record, text } from './decode'

/** How the identifier of a category created by a person starts. */
const CUSTOM_PREFIX = 'custom-'

/** Category of an entry. */
export type Category = {
  readonly id: string
  readonly label: string
  readonly icon: string
  /** A removed category still names old entries, but takes no new one. */
  readonly removed: boolean
  /** Only for money that comes in, such as a salary. */
  readonly income: boolean
  /** Created by a person, who can remove it. */
  readonly custom: boolean
}

/** What a person types about a category. An empty icon gets the usual one. */
export type CategoryInput = { readonly label: string; readonly icon: string }

/** Reads every category, the removed ones included. */
export async function fetchCategories(signal: AbortSignal): Promise<readonly Category[]> {
  return list(await getJson('/categories', signal), 'categories', parseCategory)
}

/** Creates a category. */
export async function createCategory(input: CategoryInput): Promise<void> {
  await sendJson('POST', '/categories', input)
}

/** Takes a category out of the new entries. The old ones keep it. */
export async function removeCategory(id: string): Promise<void> {
  await sendJson('DELETE', `/categories/${id}`)
}

function parseCategory(value: unknown): Category {
  const source = record(value, 'category')
  const id = text(source, 'id')
  return {
    id,
    custom: id.startsWith(CUSTOM_PREFIX),
    label: text(source, 'label'),
    icon: text(source, 'icon'),
    removed: flag(source, 'removed'),
    income: source['income'] === true, // the ledger leaves it out when it is false
  }
}
