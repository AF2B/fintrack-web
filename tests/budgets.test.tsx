import { screen, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { BUDGET_STATUS_LABELS, BUDGET_TEXTS } from '../src/constants/budgets'
import { FIELD_LABELS, FORM_TEXTS } from '../src/constants/fields'
import { HOME_TEXTS } from '../src/constants/home'
import { PATHS } from '../src/constants/paths'
import { useMonthChoice } from '../src/hooks/useMonth'
import { renderApp } from './renderApp'
import { GOALS, HOME } from './samples'
import { stubServer } from './server'

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))

describe('budgets', () => {
  it('shows what is left of each one', async () => {
    stubServer({ ...HOME, 'GET /goals': GOALS })
    renderApp(PATHS.goals)

    const over = await screen.findByRole('row', { name: /Moradia/ })
    expect(over).toHaveTextContent(BUDGET_STATUS_LABELS.over)
    expect(over).toHaveTextContent(/-R\$\s100,00/)
    expect(over).toHaveTextContent('107,1%')
    const free = screen.getByRole('row', { name: /Lazer/ })
    expect(free).toHaveTextContent(BUDGET_STATUS_LABELS.none)
    expect(free).toHaveTextContent(BUDGET_TEXTS.noLimit)
  })

  it.each([
    { typed: '1.500', cents: 150_000 },
    { typed: '', cents: 0 },
  ])('is set to "$typed"', async ({ typed, cents }) => {
    const sent = stubServer({
      ...HOME,
      'GET /goals': GOALS,
      'PUT /budgets/2026-04/moradia': new Response(null, { status: 204 }),
    })
    renderApp(PATHS.goals)

    await userEvent.click(await screen.findByRole('button', { name: 'Definir Moradia' }))
    const limit = screen.getByLabelText(FIELD_LABELS.limit_cents)
    expect(limit).toHaveValue('1.400,00')
    await userEvent.clear(limit)
    if (typed !== '') {
      await userEvent.type(limit, typed)
    }
    await userEvent.click(screen.getByRole('button', { name: FORM_TEXTS.save }))

    expect(sent.find(({ method }) => method === 'PUT')?.body).toEqual({ limit_cents: cents })
  })

  it('is on the first page only while under pressure', async () => {
    stubServer(HOME)
    renderApp('/')

    const pressure = await screen.findByRole('region', { name: BUDGET_TEXTS.pressure })
    expect(await within(pressure).findByText(/Moradia/)).toBeVisible()
    expect(within(pressure).queryByText(/Lazer/)).not.toBeInTheDocument()

    await userEvent.selectOptions(screen.getByLabelText(HOME_TEXTS.month), '2026-03')
    expect(await screen.findByText(HOME_TEXTS.noSpending)).toBeVisible()
    expect(screen.queryByRole('region', { name: BUDGET_TEXTS.pressure })).not.toBeInTheDocument()
  })
})
