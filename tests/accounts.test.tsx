import { screen, waitFor, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { ACCOUNT_TEXTS } from '../src/constants/accounts'
import { ENTRY_TEXTS } from '../src/constants/entries'
import { FIELD_LABELS, FIELD_PROBLEMS, FORM_TEXTS } from '../src/constants/fields'
import { useMonthChoice } from '../src/hooks/useMonth'
import { renderApp } from './renderApp'
import { HOME, RENT, SHEET } from './samples'
import { stubServer } from './server'

const BANK = {
  id: 'bank',
  name: 'Banco',
  initial_cents: -10_000,
  removed: false,
  balance_cents: 250_000,
}
const WALLET = { ...BANK, id: 'wallet', name: 'Carteira', initial_cents: 0, balance_cents: 5000 }
const OLD = { ...BANK, id: 'old', name: 'Antiga', removed: true }
const TRANSFER = {
  id: 't1',
  from: 'old',
  to: 'wallet',
  amount_cents: 5000,
  date: '2026-04-10',
  note: 'saque',
}
const PAGE = { 'GET /accounts': [BANK, WALLET, OLD], 'GET /transfers': [TRANSFER] }
const noContent = () => new Response(null, { status: 204 })

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))

describe('page of accounts', () => {
  it('shows what each account has, and names a removed one only in old transfers', async () => {
    stubServer(PAGE)
    renderApp('/contas')

    expect(
      await screen.findByRole('row', { name: /Banco R\$\s2\.500,00 -R\$\s100,00/ }),
    ).toBeVisible()
    expect(screen.queryByRole('row', { name: /^Antiga/ })).not.toBeInTheDocument()
    expect(
      await screen.findByRole('row', { name: /10\/04\/2026 Antigasaque Carteira R\$\s50,00/ }),
    ).toBeVisible()
  })

  it('creates an account that starts in debt', async () => {
    const sent = stubServer({ ...PAGE, 'POST /accounts': new Response('{}', { status: 201 }) })
    renderApp('/contas')

    await userEvent.click(await screen.findByRole('button', { name: ACCOUNT_TEXTS.add }))
    const dialog = screen.getByRole('dialog', { name: ACCOUNT_TEXTS.add })
    await userEvent.type(within(dialog).getByLabelText(FIELD_LABELS.name), 'Poupança')
    await userEvent.type(within(dialog).getByLabelText(FIELD_LABELS.initial_cents), '-1.234,5')
    await userEvent.click(within(dialog).getByRole('button', { name: FORM_TEXTS.save }))

    await waitFor(() => expect(dialog).not.toBeInTheDocument())
    expect(sent.find(({ method }) => method === 'POST')?.body).toEqual({
      name: 'Poupança',
      initial_cents: -123_450,
    })
  })

  it('moves money only between two different accounts', async () => {
    const sent = stubServer({ ...PAGE, 'POST /transfers': noContent })
    renderApp('/contas')

    await userEvent.click(await screen.findByRole('button', { name: ACCOUNT_TEXTS.transfer }))
    const dialog = screen.getByRole('dialog', { name: ACCOUNT_TEXTS.transfer })
    await userEvent.type(within(dialog).getByLabelText(FIELD_LABELS.amount_cents), '30')
    await userEvent.selectOptions(within(dialog).getByLabelText(FIELD_LABELS.to), 'Banco')
    await userEvent.click(within(dialog).getByRole('button', { name: FORM_TEXTS.save }))
    expect(within(dialog).getByText(FIELD_PROBLEMS.to ?? '')).toBeVisible()
    expect(sent.some(({ method }) => method === 'POST')).toBe(false)

    await userEvent.selectOptions(within(dialog).getByLabelText(FIELD_LABELS.to), 'Carteira')
    await userEvent.click(within(dialog).getByRole('button', { name: FORM_TEXTS.save }))
    await waitFor(() => expect(dialog).not.toBeInTheDocument())
    expect(sent.find(({ method }) => method === 'POST')?.body).toMatchObject({
      from: 'bank',
      to: 'wallet',
      amount_cents: 3000,
    })
  })
})

describe('account of an entry', () => {
  const answers = {
    ...HOME,
    ...PAGE,
    'GET /transactions?month=2026-04': {
      ...SHEET,
      transactions: [{ ...RENT, account: 'bank' }],
    },
  }

  it('is kept when something else changes', async () => {
    const sent = stubServer({ ...answers, 'PUT /transactions/rent': noContent })
    renderApp('/')

    await userEvent.click(await screen.findByRole('button', { name: 'Editar Aluguel' }))
    const dialog = screen.getByRole('dialog', { name: ENTRY_TEXTS.edit })
    expect(within(dialog).getByLabelText(FIELD_LABELS.account)).toHaveValue('bank')
    await userEvent.click(within(dialog).getByRole('button', { name: FORM_TEXTS.save }))
    await waitFor(() => expect(dialog).not.toBeInTheDocument())
    expect(sent.find(({ method }) => method === 'PUT')?.body).toMatchObject({ account: 'bank' })
  })

  it('is kept even when the accounts cannot be read', async () => {
    const sent = stubServer({
      ...answers,
      'GET /accounts': new Response('{}', { status: 503 }),
      'PUT /transactions/rent': noContent,
    })
    renderApp('/')

    await userEvent.click(await screen.findByRole('button', { name: 'Editar Aluguel' }))
    await userEvent.click(screen.getByRole('button', { name: FORM_TEXTS.save }))
    await waitFor(() =>
      expect(sent.find(({ method }) => method === 'PUT')?.body).toMatchObject({ account: 'bank' }),
    )
  })

  it('changes for several entries at once', async () => {
    const sent = stubServer({ ...answers, 'POST /transactions/account': noContent })
    renderApp('/')

    await userEvent.click(await screen.findByRole('checkbox', { name: ENTRY_TEXTS.markAll }))
    await userEvent.selectOptions(screen.getByLabelText(ENTRY_TEXTS.moveTo), 'Carteira')
    await userEvent.click(screen.getByRole('button', { name: ENTRY_TEXTS.move }))
    await waitFor(() =>
      expect(sent.find(({ method }) => method === 'POST')?.body).toEqual({
        ids: ['rent'],
        account: 'wallet',
      }),
    )
  })
})
