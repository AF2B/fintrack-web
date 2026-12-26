import { screen, waitFor } from '@testing-library/react'
import { describe, expect, it } from 'vitest'

import { PATHS } from '../src/constants/paths'
import table from '../src/pages/shared/Table.module.css'
import { renderApp } from './renderApp'
import { COMMITMENTS, FORECAST, GOALS, HISTORY, HOME } from './samples'
import { stubServer } from './server'

const CARD = {
  id: 'card',
  name: 'Cartão',
  initial_cents: 0,
  removed: false,
  balance_cents: -30_000,
  card: { closing_day: 25, due_day: 5 },
}
const STATEMENT = {
  closes_on: '2026-03-25',
  due_on: '2026-04-05',
  count: 2,
  amount_cents: 35_000,
  remaining_cents: 30_000,
  payable_cents: 30_000,
  closed: true,
}
const TRANSFER = {
  id: 'transfer',
  from: 'card',
  to: 'card',
  amount_cents: 5000,
  date: '2026-04-10',
  note: '',
}
const [YEAR] = HISTORY.years

const SERVER = {
  ...HOME,
  ...COMMITMENTS,
  'GET /months/forecast': FORECAST,
  'GET /goals': GOALS,
  'GET /archives': { ...HISTORY, years: [{ ...YEAR, year: 2025 }, YEAR] },
  'GET /accounts': [CARD],
  'GET /accounts/card/statements': [STATEMENT],
  'GET /transfers': [TRANSFER],
}

/** Pages with tables that become blocks on a phone, and how many each one has. */
const PAGES = [
  { path: PATHS.accounts, tables: 3 },
  { path: PATHS.commitments, tables: 3 },
  { path: PATHS.goals, tables: 1 },
  { path: PATHS.history, tables: 3 },
] as const

const stackedTables = () =>
  screen
    .queryAllByRole('table')
    .filter((element): element is HTMLTableElement => element.matches(`.${table['stacked']}`))

describe('line of a table on a phone', () => {
  it.each(PAGES)('has the title of each column in $path', async ({ path, tables }) => {
    stubServer(SERVER)
    renderApp(path)

    await waitFor(() => expect(stackedTables()).toHaveLength(tables))
    for (const { tHead, tBodies } of stackedTables()) {
      const titles = [...(tHead?.rows[0]?.cells ?? [])]
      const [, ...cells] = tBodies[0]?.rows[0]?.cells ?? []
      expect(cells).toHaveLength(titles.length - 1)
      for (const cell of cells.filter((other) => !other.matches(`.${table['actions']}`))) {
        expect(cell.dataset['label']).toBe(titles[cell.cellIndex]?.textContent)
      }
    }
  })
})
