import { screen, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { ENTRY_TEXTS } from '../src/constants/entries'
import { useMonthChoice } from '../src/hooks/useMonth'
import { renderApp } from './renderApp'
import { HOME, RENT, SHEET } from './samples'
import { stubServer } from './server'

const OLD = { ...RENT, id: 'old', date: '2026-03-06', note: 'com multa' }
const SUMMARY = {
  income_cents: 0,
  expense_cents: 450000,
  balance_cents: -450000,
  spending_rate_bp: 0,
}

const MATCH = 'GET /transactions?month=2026-04&search=alu'

/** Types a search, and looks for it in every month. */
async function searchEverywhere(answer: object) {
  const sent = stubServer({
    ...HOME,
    [MATCH]: SHEET,
    'GET /transactions/search?search=alu': answer,
  })
  renderApp('/')
  await userEvent.type(await screen.findByLabelText(ENTRY_TEXTS.search), 'alu')
  await userEvent.click(screen.getByRole('button', { name: ENTRY_TEXTS.everyMonth }))
  return { sent, dialog: within(await screen.findByRole('dialog')) }
}

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))

describe('search in every month', () => {
  it('lists what was found with the totals, and opens the month of an entry', async () => {
    const { dialog } = await searchEverywhere({
      transactions: [RENT, OLD],
      count: 3,
      summary: SUMMARY,
    })

    expect(await dialog.findByText(ENTRY_TEXTS.foundCount(2, 3))).toBeVisible()
    expect(dialog.getByText(/R\$\s4\.500,00/)).toBeVisible()
    expect(dialog.getByRole('row', { name: /06\/03\/2026/ })).toHaveTextContent('com multa')
    await userEvent.click(dialog.getByRole('button', { name: /Abrir o mês .* 06\/03\/2026/ }))

    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
    expect(useMonthChoice.getState().chosen).toBe('2026-03')
  })

  it('tells when no month has it', async () => {
    const { dialog } = await searchEverywhere({
      transactions: [],
      count: 0,
      summary: { ...SUMMARY, expense_cents: 0, balance_cents: 0 },
    })
    expect(await dialog.findByText(ENTRY_TEXTS.foundNothing)).toBeVisible()
  })

  it('is only offered with a filter', async () => {
    stubServer(HOME)
    renderApp('/')
    await screen.findByLabelText(ENTRY_TEXTS.search)
    expect(screen.queryByRole('button', { name: ENTRY_TEXTS.everyMonth })).not.toBeInTheDocument()
  })
})
