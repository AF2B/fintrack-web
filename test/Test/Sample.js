import { readFileSync } from 'node:fs'

const read = (name) =>
  JSON.parse(readFileSync(new URL(`../../contract/${name}.json`, import.meta.url), 'utf8'))

/** Read once, when the tests start. */
export const contract = {
  accounts: read('accounts'),
  commitments: read('commitments'),
  coupons: read('coupons'),
  goals: read('goals'),
  history: read('history'),
  home: read('home'),
  journal: read('journal'),
  simulation: read('simulation'),
}
