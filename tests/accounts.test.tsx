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
    const sent = stubServer({
      ...PAGE,
      'POST /accounts': { id: 'new' },
    })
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

  it('corrects a transfer, even of a removed account', async () => {
    const sent = stubServer({ ...PAGE, 'PUT /transfers/t1': noContent })
    renderApp('/contas')

    await userEvent.click(await screen.findByRole('button', { name: /^Editar .*Antiga/ }))
    const dialog = screen.getByRole('dialog', { name: ACCOUNT_TEXTS.editTransfer })
    const from = within(dialog).getByLabelText(FIELD_LABELS.from)
    expect(from).toHaveValue('old')
    expect(from).toHaveDisplayValue('Antiga (excluída)')
    const amount = within(dialog).getByLabelText(FIELD_LABELS.amount_cents)
    expect(amount).toHaveValue('50,00')
    await userEvent.clear(amount)
    await userEvent.type(amount, '45')
    await userEvent.click(within(dialog).getByRole('button', { name: FORM_TEXTS.save }))

    await waitFor(() => expect(dialog).not.toBeInTheDocument())
    expect(sent.find(({ method }) => method === 'PUT')).toMatchObject({
      path: '/transfers/t1',
      body: { from: 'old', to: 'wallet', amount_cents: 4500, date: '2026-04-10', note: 'saque' },
    })
  })

  it('lists what is in a statement', async () => {
    const card = { ...WALLET, id: 'card', name: 'Cartão', card: { closing_day: 25, due_day: 5 } }
    stubServer({
      ...PAGE,
      'GET /categories': HOME['GET /categories'],
      'GET /accounts': [card],
      'GET /accounts/card/statements': [
        {
          closes_on: '2026-03-25',
          due_on: '2026-04-05',
          count: 1,
          amount_cents: 150_000,
          remaining_cents: 0,
          payable_cents: 0,
          closed: true,
        },
      ],
      'GET /accounts/card/statements/2026-03-25': {
        transactions: [RENT],
        count: 1,
        summary: SHEET.summary,
      },
    })
    renderApp('/contas')

    const name = ACCOUNT_TEXTS.entriesOf('05/04/2026')
    await userEvent.click(await screen.findByRole('button', { name }))
    const dialog = within(screen.getByRole('dialog', { name }))
    expect(await dialog.findByRole('row', { name: /Aluguel/ })).toBeVisible()
    expect(dialog.queryByRole('button', { name: /Abrir o mês/ })).not.toBeInTheDocument()
  })

  it('pays the closed statement of a card with a transfer', async () => {
    const card = { ...WALLET, id: 'card', name: 'Cartão', card: { closing_day: 25, due_day: 5 } }
    const otherCard = { ...card, id: 'other', name: 'Cartão da loja' }
    const statement = {
      closes_on: '2026-03-25',
      due_on: '2026-04-05',
      count: 2,
      amount_cents: 35_000,
      remaining_cents: 30_000,
      payable_cents: 30_000,
      closed: true,
    }
    const sent = stubServer({
      ...PAGE,
      'GET /accounts': [otherCard, card, BANK],
      'GET /accounts/other/statements': [],
      'GET /accounts/card/statements': [
        {
          ...statement,
          closes_on: '2026-02-25',
          due_on: '2026-03-05',
          remaining_cents: 0,
          payable_cents: 0,
        },
        statement,
        {
          ...statement,
          closes_on: '2026-04-25',
          due_on: '2026-05-05',
          remaining_cents: 0,
          payable_cents: 0,
          closed: false,
        },
        {
          ...statement,
          closes_on: '2026-05-25',
          due_on: '2026-06-05',
          remaining_cents: 0,
          payable_cents: 0,
          closed: false,
        },
      ],
      'POST /transfers': noContent,
    })
    renderApp('/contas')

    expect(await screen.findByRole('row', { name: /^05\/05\/2026 .* Aberta/ })).toBeVisible()
    expect(screen.getByRole('row', { name: /^05\/06\/2026 .* Futura/ })).toBeVisible()
    expect(
      screen.getByRole('row', {
        name: /^05\/03\/2026 .* Paga Lançamentos$/,
      }),
    ).toBeVisible()
    expect(
      screen.getByRole('row', { name: /^05\/04\/2026 .* FechadaFalta R\$\s300,00/ }),
    ).toBeVisible()
    await userEvent.click(screen.getByRole('button', { name: /^Pagar/ }))
    await userEvent.click(screen.getByRole('button', { name: FORM_TEXTS.save }))
    await waitFor(() =>
      expect(sent.find(({ method }) => method === 'POST')?.body).toMatchObject({
        from: 'bank',
        to: 'card',
        amount_cents: 30_000,
      }),
    )
  })

  it('keeps the days of a card', async () => {
    const card = { ...BANK, card: { closing_day: 25, due_day: 5 } }
    const sent = stubServer({
      ...PAGE,
      'GET /accounts': [card],
      'GET /accounts/bank/statements': [],
      'PUT /accounts/bank': noContent,
    })
    renderApp('/contas')

    await userEvent.click(await screen.findByRole('button', { name: 'Editar Banco' }))
    const day = screen.getByLabelText(FIELD_LABELS.due_day)
    await userEvent.clear(day)
    await userEvent.type(day, '7')
    await userEvent.click(screen.getByRole('button', { name: FORM_TEXTS.save }))
    await waitFor(() =>
      expect(sent.find(({ method }) => method === 'PUT')?.body).toEqual({
        name: 'Banco',
        initial_cents: -10_000,
        card: { closing_day: 25, due_day: 7 },
      }),
    )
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

    await userEvent.click(await screen.findByRole('button', { name: /^Editar Aluguel,/ }))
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

    await userEvent.click(await screen.findByRole('button', { name: /^Editar Aluguel,/ }))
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

describe('scheduled payment of a statement', () => {
  const card = {
    ...BANK,
    id: 'card',
    name: 'Cartão',
    card: { closing_day: 25, due_day: 5 },
  }
  const statement = {
    closes_on: '2026-03-25',
    due_on: '2026-04-05',
    count: 2,
    amount_cents: 35_000,
    closed: true,
  }

  it.each([
    { remaining: 0, scheduled: 35_000, state: /Pagamento agendadoLançamentos$/, canPay: false },
    { remaining: 5000, scheduled: 30_000, state: /R\$\s300,00 agendados/, canPay: true },
  ])('leaves $remaining to pay', async ({ remaining, scheduled, state, canPay }) => {
    stubServer({
      ...PAGE,
      'GET /accounts': [card, BANK],
      'GET /accounts/card/statements': [
        {
          ...statement,
          remaining_cents: remaining,
          scheduled_cents: scheduled,
          payable_cents: remaining,
        },
      ],
    })
    renderApp('/contas')

    const row = await screen.findByRole('row', { name: /^05\/04\/2026/ })
    expect(row).toHaveTextContent(state)
    expect(within(row).queryAllByRole('button', { name: /^Pagar/ })).toHaveLength(canPay ? 1 : 0)
  })
  it('names what is owed from before, and offers to pay it too', async () => {
    stubServer({
      ...PAGE,
      'GET /accounts': [card, BANK],
      'GET /accounts/card/statements': [
        { ...statement, remaining_cents: 35_000, carried_cents: 7000, payable_cents: 42_000 },
      ],
    })
    renderApp('/contas')

    const row = await screen.findByRole('row', { name: /^05\/04\/2026/ })
    expect(row).toHaveTextContent(/Mais R\$\s70,00 de antes destas faturas/)
    await userEvent.click(within(row).getByRole('button', { name: /^Pagar/ }))
    expect(screen.getByLabelText(FIELD_LABELS.amount_cents)).toHaveValue('420,00')
  })
})
