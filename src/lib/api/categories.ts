import { getJson } from './client'
import { flag, list, record, text } from './decode'

/** Category of an entry. */
export type Category = {
  readonly id: string
  readonly label: string
  readonly icon: string
  /** A removed category still names old entries, but takes no new one. */
  readonly removed: boolean
}

/** Reads every category, the removed ones included. */
export async function fetchCategories(signal: AbortSignal): Promise<readonly Category[]> {
  return list(await getJson('/categories', signal), 'categories', parseCategory)
}

function parseCategory(value: unknown): Category {
  const source = record(value, 'category')
  return {
    id: text(source, 'id'),
    label: text(source, 'label'),
    icon: text(source, 'icon'),
    removed: flag(source, 'removed'),
  }
}
