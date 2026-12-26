import { screen, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { BUDGET_STATUS_LABELS, BUDGET_TEXTS } from '../src/constants/budgets'
import { FIELD_LABELS, FORM_TEXTS } from '../src/constants/fields'
import { HOME_TEXTS } from '../src/constants/home'
import { PATHS } from '../src/constants/paths'
import { ERROR_TEXTS } from '../src/constants/remote'
import { useMonthChoice } from '../src/hooks/useMonth'
import { renderApp } from './renderApp'
import { GOALS, HOME } from './samples'
import { problem, stubServer } from './server'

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

  it('tells what is usually spent while a limit is chosen', async () => {
    stubServer({
      ...HOME,
      'GET /goals': GOALS,
      'GET /budgets/2026-04/usual': {
        months: 3,
        categories: [{ category: 'moradia', average_cents: 123_456 }],
      },
    })
    renderApp(PATHS.goals)

    await userEvent.click(await screen.findByRole('button', { name: 'Definir Moradia' }))
    expect(await screen.findByText(/costuma gastar R\$\s1\.234,56 .* 3 meses/)).toBeVisible()
    await userEvent.click(screen.getByRole('button', { name: FORM_TEXTS.cancel }))
    await userEvent.click(screen.getByRole('button', { name: 'Definir Lazer' }))
    expect(screen.queryByText(/costuma gastar/)).not.toBeInTheDocument()
  })

  it('adds them up, and tells what was spent outside them', async () => {
    stubServer({ ...HOME, 'GET /goals': GOALS })
    renderApp(PATHS.goals)

    expect(await screen.findByText(BUDGET_TEXTS.unplanned)).toBeVisible()
    expect(screen.getByText(/^R\$\s25,00$/)).toBeVisible()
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

  it('repeats the limits of an earlier month, or says that there are none', async () => {
    let answer = new Response(null, { status: 204 })
    const sent = stubServer({
      ...HOME,
      'GET /goals': GOALS,
      'POST /budgets/2026-04/copy': () => answer,
    })
    renderApp(PATHS.goals)

    const copy = await screen.findByRole('button', { name: BUDGET_TEXTS.copy })
    await userEvent.click(copy)
    expect(sent.at(-1)?.path).not.toBe('/budgets/2026-04/copy') // reloaded after it
    expect(screen.queryByRole('alert')).not.toBeInTheDocument()

    answer = problem(409, 'nothing_to_copy')
    await userEvent.click(copy)
    expect(await screen.findByRole('alert')).toHaveTextContent(ERROR_TEXTS['nothing_to_copy'] ?? '')
  })

  it('keeps the focus on the month while a person goes through the months', async () => {
    stubServer({
      ...HOME,
      'GET /goals': GOALS,
      'POST /budgets/2026-04/copy': problem(409, 'nothing_to_copy'),
    })
    renderApp(PATHS.goals)
    await userEvent.click(await screen.findByRole('button', { name: BUDGET_TEXTS.copy }))
    expect(await screen.findByRole('alert')).toBeVisible()

    const month = screen.getByLabelText(HOME_TEXTS.month)
    month.focus()
    await userEvent.selectOptions(month, '2026-03')

    expect(screen.getByLabelText(HOME_TEXTS.month)).toHaveValue('2026-03')
    expect(screen.getByLabelText(HOME_TEXTS.month)).toHaveFocus()
    expect(screen.queryByText(ERROR_TEXTS['nothing_to_copy'] ?? '')).not.toBeInTheDocument()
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
