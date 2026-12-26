import { screen, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { CHANGE_TEXTS } from '../src/constants/changes'
import { HOME_TEXTS } from '../src/constants/home'
import { useMonthChoice } from '../src/hooks/useMonth'
import { renderApp } from './renderApp'
import { HOME, NO_CHANGES } from './samples'
import { stubServer } from './server'

const change = (total: number, previous: number) => ({
  total_cents: total,
  previous_cents: previous,
  difference_cents: total - previous,
})

const CHANGES = {
  previous_month: '2026-03',
  until: '2026-04-15',
  expense: change(150_000, 140_000),
  categories: [
    { category: 'moradia', ...change(150_000, 130_000) },
    { category: 'lazer', ...change(0, 10_000) },
  ],
}

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))

describe('comparison with the month before', () => {
  it('tells how much changed, and where', async () => {
    stubServer({ ...HOME, 'GET /months/2026-04/changes': CHANGES })
    renderApp('/')

    const panel = within(await screen.findByRole('region', { name: CHANGE_TEXTS.title }))
    expect(
      await panel.findByText(/R\$\s100,00 a mais que em março de 2026\. .* até o dia 15/),
    ).toBeVisible()
    expect(panel.getByRole('row', { name: /Moradia/ })).toHaveTextContent(/\+ R\$\s200,00/)
    expect(panel.getByRole('row', { name: /Lazer/ })).toHaveTextContent(/− R\$\s100,00/)
  })

  it.each([
    { expense: change(100, 300), text: /R\$\s2,00 a menos que em março/ },
    { expense: change(300, 300), text: /o mesmo que em março/ },
  ])('says "$text"', async ({ expense, text }) => {
    stubServer({
      ...HOME,
      'GET /months/2026-04/changes': { ...NO_CHANGES, expense },
    })
    renderApp('/')

    expect(await screen.findByText(text)).toBeVisible()
  })

  it('is silent without a month to compare with, or before the month starts', async () => {
    stubServer({
      ...HOME,
      'GET /months': { current: '2026-03', months: ['2026-04', '2026-03'] },
      'GET /months/2026-04/changes': CHANGES,
    })
    renderApp('/')

    expect(await screen.findByText(HOME_TEXTS.noSpending)).toBeVisible()
    await userEvent.selectOptions(screen.getByLabelText(HOME_TEXTS.month), '2026-04')
    expect(await screen.findByRole('region', { name: HOME_TEXTS.spending })).toBeVisible()
    expect(screen.queryByRole('region', { name: CHANGE_TEXTS.title })).not.toBeInTheDocument()
  })
})
