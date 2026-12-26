import { screen, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { ENTRY_TEXTS } from '../src/constants/entries'
import { FORECAST_TEXTS } from '../src/constants/forecast'
import { HOME_TEXTS } from '../src/constants/home'
import { PATHS } from '../src/constants/paths'
import { useMonthChoice } from '../src/hooks/useMonth'
import { renderApp } from './renderApp'
import { COMMITMENTS, HOME, UPCOMING } from './samples'
import { stubServer } from './server'

const toAccount = (id: string, name: string) => ({
  id,
  name,
  initial_cents: 0,
  balance_cents: 0,
  removed: false,
})

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))

describe('forecast', () => {
  it('shows the balance that each month ends with', async () => {
    stubServer(COMMITMENTS)
    renderApp(PATHS.commitments)

    const panel = await screen.findByRole('region', { name: FORECAST_TEXTS.title })
    const row = await within(panel).findByRole('row', { name: /abril de 2026/ })
    expect(row).toHaveTextContent(/R\$\s4\.500,00.*R\$\s5\.000,00.*R\$\s1\.500,00/)
  })
})

describe('upcoming expenses', () => {
  it('tells which ones are not recorded yet', async () => {
    stubServer({ ...HOME, 'GET /transactions/upcoming': UPCOMING })
    renderApp('/')

    const panel = await screen.findByRole('region', { name: FORECAST_TEXTS.upcoming })
    expect(await within(panel).findByRole('row', { name: /Aluguel/ })).not.toHaveTextContent(
      FORECAST_TEXTS.notRecorded,
    )
    expect(within(panel).getByRole('row', { name: /Internet/ })).toHaveTextContent(
      FORECAST_TEXTS.notRecorded,
    )
  })

  it('tells apart equal expenses of two accounts', async () => {
    const [, fee] = UPCOMING.expenses
    stubServer({
      ...HOME,
      'GET /accounts': [toAccount('bank', 'Banco'), toAccount('wallet', 'Carteira')],
      'GET /transactions/upcoming': {
        ...UPCOMING,
        expenses: [
          { ...fee, account: 'bank' },
          { ...fee, account: 'wallet' },
        ],
      },
    })
    renderApp('/')

    const panel = await screen.findByRole('region', { name: FORECAST_TEXTS.upcoming })
    expect(await within(panel).findByRole('row', { name: /Internet.*Banco/ })).toBeVisible()
    expect(within(panel).getByRole('row', { name: /Internet.*Carteira/ })).toBeVisible()
  })

  it('puts the statement of a card among them, by day, with what is left', async () => {
    const statement = {
      account: 'card',
      name: 'Cartão',
      due_on: '2026-04-01',
      remaining_cents: 30_000,
    }
    stubServer({
      ...HOME,
      'GET /transactions/upcoming': { ...UPCOMING, statements: [statement] },
    })
    renderApp('/')

    const panel = await screen.findByRole('region', { name: FORECAST_TEXTS.upcoming })
    const link = await within(panel).findByRole('link', {
      name: FORECAST_TEXTS.statementOf('Cartão'),
    })
    expect(link).toHaveAttribute('href', '/contas')
    const [, first] = within(panel).getAllByRole('row')
    expect(first).toHaveAccessibleName(/^01\/04\/2026 Fatura · Cartão R\$\s300,00$/)
  })

  it('warns about a statement that was not paid in time', async () => {
    const statement = {
      account: 'card',
      name: 'Cartão',
      due_on: '2026-03-28',
      remaining_cents: 30_000,
      overdue: true,
    }
    stubServer({
      ...HOME,
      'GET /transactions/upcoming': { days: 7, expenses: [], statements: [statement] },
    })
    renderApp('/')

    const panel = await screen.findByRole('region', { name: FORECAST_TEXTS.upcoming })
    expect(await within(panel).findByText(FORECAST_TEXTS.overdue)).toBeVisible()
  })

  it('stay out of another month, and of a page without any', async () => {
    const sent = stubServer({ ...HOME, 'GET /transactions/upcoming': UPCOMING })
    renderApp('/')
    await screen.findByRole('region', { name: FORECAST_TEXTS.upcoming })
    await userEvent.selectOptions(screen.getByLabelText(HOME_TEXTS.month), '2026-03')

    expect(await screen.findByText(ENTRY_TEXTS.empty)).toBeVisible()
    expect(screen.queryByRole('region', { name: FORECAST_TEXTS.upcoming })).not.toBeInTheDocument()
    expect(sent.filter(({ path }) => path === '/transactions/upcoming')).toHaveLength(1)
  })
})
