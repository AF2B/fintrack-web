import { fireEvent, screen, waitFor, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'

import { BUDGET_TEXTS } from '../src/constants/budgets'
import { COMMITMENT_TEXTS } from '../src/constants/commitments'
import { ENTRY_TEXTS } from '../src/constants/entries'
import { FIELD_LABELS, FORM_TEXTS } from '../src/constants/fields'
import { HOME_TEXTS } from '../src/constants/home'
import { ERROR_TEXTS, REMOTE_TEXTS } from '../src/constants/remote'
import { useMonthChoice } from '../src/hooks/useMonth'
import { renderApp } from './renderApp'
import { EMPTY_SHEET, HOME, RENT, SALARY, SHEET } from './samples'
import { problem, REQUEST_ID, type SentRequest, stubServer } from './server'

const CINEMA = { ...RENT, id: 'cinema', description: 'Cinema', amount_cents: 4500 }

/** Descriptions of the list, from the first to the last. */
const listed = () =>
  screen
    .getAllByRole('checkbox', { name: /^Marcar (?!todos)/ })
    .map((box) => box.getAttribute('aria-label')?.replace(/^Marcar (.*), .*$/, '$1'))

const attempts = (sent: readonly SentRequest[]) => sent.filter(({ method }) => method === 'POST')

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))
afterEach(() => vi.useRealTimers())

describe('month', () => {
  it('shows the totals and the entries', async () => {
    stubServer(HOME)
    renderApp('/')

    const row = await screen.findByRole('row', { name: /Aluguel/ })
    expect(row).toHaveTextContent('06/04/2026')
    expect(row).toHaveTextContent('🏠 Moradia')
    expect(row).toHaveTextContent('Saída')
    expect(row).toHaveTextContent(/− R\$\s1\.500,00/)
    expect(screen.getByRole('row', { name: /Salário/ })).toHaveTextContent('1/3')
    const summary = screen.getByLabelText(HOME_TEXTS.summary)
    expect(summary).toHaveTextContent(/R\$\s3\.500,00/)
    expect(summary).toHaveTextContent('30%')
  })

  it('puts the entries in the order that a person chooses', async () => {
    const sameAmount = { ...RENT, id: 'rent-2', description: 'Aluguel da vaga' }
    const transactions = [SALARY, RENT, sameAmount, { ...CINEMA, date: '2026-04-20' }]
    stubServer({ ...HOME, 'GET /transactions?month=2026-04': { ...SHEET, transactions, count: 4 } })
    renderApp('/')

    const order = await screen.findByLabelText(ENTRY_TEXTS.order)
    expect(listed()).toEqual(['Salário', 'Aluguel', 'Aluguel da vaga', 'Cinema'])
    await userEvent.selectOptions(order, 'Mais recentes')
    expect(listed()).toEqual(['Cinema', 'Aluguel', 'Aluguel da vaga', 'Salário'])
    await userEvent.selectOptions(order, 'Maior valor')
    expect(listed()).toEqual(['Salário', 'Aluguel', 'Aluguel da vaga', 'Cinema'])
  })

  it.each([
    { from: 'the summary', panel: HOME_TEXTS.spending },
    { from: 'a budget under pressure', panel: BUDGET_TEXTS.pressure },
  ])('opens the entries of a category from $from', async ({ panel }) => {
    const sent = stubServer({
      ...HOME,
      'GET /transactions?month=2026-04&category=moradia&direction=saida': {
        ...SHEET,
        transactions: [RENT],
      },
    })
    renderApp('/')

    const place = within(await screen.findByRole('region', { name: panel }))
    await userEvent.click(await place.findByRole('button', { name: /Moradia/ }))
    await waitFor(() => expect(listed()).toEqual(['Aluguel']))
    expect(sent.at(-1)).toMatchObject({ method: 'GET' })
    expect(screen.getByRole('region', { name: ENTRY_TEXTS.title })).toHaveFocus()
    expect(screen.getByLabelText(FIELD_LABELS.category)).toHaveValue('moradia')
  })

  it('lists what is in no account', async () => {
    const bank = {
      id: 'bank',
      name: 'Banco',
      initial_cents: 0,
      balance_cents: 0,
      removed: false,
    }
    stubServer({
      ...HOME,
      'GET /accounts': [bank],
      'GET /transactions?month=2026-04&account=none': { ...SHEET, transactions: [RENT] },
    })
    renderApp('/')

    const account = await screen.findByLabelText(FIELD_LABELS.account)
    await userEvent.selectOptions(account, 'Sem conta')
    await waitFor(() => expect(listed()).toEqual(['Aluguel']))
  })

  it('opens another month', async () => {
    stubServer(HOME)
    renderApp('/')

    await userEvent.selectOptions(await screen.findByLabelText(HOME_TEXTS.month), 'março de 2026')

    expect(await screen.findByText(ENTRY_TEXTS.empty)).toBeVisible()
    expect(screen.getByText(HOME_TEXTS.noSpending)).toBeVisible()
    expect(screen.getByText(HOME_TEXTS.noIncome)).toBeVisible()
  })

  it('does not offer changes in a closed month', async () => {
    stubServer({ ...HOME, 'GET /transactions?month=2026-04': { ...SHEET, closed: true } })
    renderApp('/')

    expect(await screen.findByRole('row', { name: /Aluguel/ })).toBeVisible()
    expect(screen.getByText(HOME_TEXTS.closed)).toBeVisible()
    expect(screen.queryByRole('button', { name: /Editar|Excluir/ })).not.toBeInTheDocument()
  })

  it('shows the request ID of a failure and recovers on retry', async () => {
    let answer: unknown = problem(401, 'unauthenticated')
    stubServer({ ...HOME, 'GET /months': () => answer })
    renderApp('/')

    const alert = await screen.findByRole('alert')
    expect(alert).toHaveTextContent(ERROR_TEXTS['unauthenticated'] ?? '')
    expect(alert).toHaveTextContent(REQUEST_ID)

    answer = HOME['GET /months']
    await userEvent.click(screen.getByRole('button', { name: REMOTE_TEXTS.retry }))
    expect(await screen.findByRole('row', { name: /Aluguel/ })).toBeVisible()
  })

  it('keeps what is on the screen, and being typed, when a refresh fails', async () => {
    vi.useFakeTimers({ toFake: ['Date'] })
    let isSignedIn = true
    const orRefused = (answer: unknown) => () =>
      isSignedIn ? answer : problem(401, 'unauthenticated')
    stubServer(
      Object.fromEntries(Object.entries(HOME).map(([path, body]) => [path, orRefused(body)])),
    )
    renderApp('/')
    await screen.findByRole('row', { name: /Aluguel/ })
    await userEvent.click(screen.getByRole('button', { name: ENTRY_TEXTS.add }))
    await userEvent.type(screen.getByLabelText(FIELD_LABELS.description), 'Mercado')

    // The person comes back to the page after the session ended.
    isSignedIn = false
    vi.advanceTimersByTime(60_000)
    fireEvent(window, new Event('visibilitychange'))

    const alert = await screen.findByRole('alert')
    expect(alert).toHaveTextContent(ERROR_TEXTS['unauthenticated'] ?? '')
    expect(screen.getByLabelText(FIELD_LABELS.description)).toHaveValue('Mercado')
    expect(screen.getByRole('row', { name: /Aluguel/ })).toBeVisible()

    isSignedIn = true
    await userEvent.click(within(alert).getByRole('button', { name: REMOTE_TEXTS.retry }))
    await waitFor(() => expect(screen.queryByRole('alert')).not.toBeInTheDocument())
  })
})

describe('filter', () => {
  it('asks the server, and says when nothing matches', async () => {
    stubServer({
      ...HOME,
      'GET /transactions?month=2026-04&category=lazer': { ...SHEET, transactions: [] },
    })
    renderApp('/')

    const bar = await screen.findByLabelText(ENTRY_TEXTS.filter)
    await userEvent.selectOptions(within(bar).getByLabelText(FIELD_LABELS.category), 'lazer')
    expect(await screen.findByText(ENTRY_TEXTS.noMatch)).toBeVisible()

    await userEvent.click(screen.getByRole('button', { name: ENTRY_TEXTS.clearFilter }))
    expect(await screen.findByRole('row', { name: /Aluguel/ })).toBeVisible()
  })
})

describe('filter by date', () => {
  it('waits for the whole year', async () => {
    const sent = stubServer({
      ...HOME,
      'GET /transactions?month=2026-04&from=2026-04-06': { ...SHEET, transactions: [RENT] },
    })
    renderApp('/')
    const from = await screen.findByLabelText(ENTRY_TEXTS.from)

    // What the browser reports while a person types 2026.
    for (const year of ['0002', '0020', '0202']) {
      fireEvent.change(from, { target: { value: `${year}-04-06` } })
    }
    expect(screen.getByRole('row', { name: /Salário/ })).toBeVisible()
    fireEvent.change(from, { target: { value: '2026-04-06' } })

    await waitFor(() =>
      expect(screen.queryByRole('row', { name: /Salário/ })).not.toBeInTheDocument(),
    )
    expect(sent.filter(({ path }) => path.includes('from='))).toHaveLength(1)

    // A browser takes up to six digits in the year.
    fireEvent.change(from, { target: { value: '20266-04-06' } })
    expect(await screen.findByRole('row', { name: /Salário/ })).toBeVisible()
    expect(screen.queryByRole('alert')).not.toBeInTheDocument()
  })
})

describe('entry', () => {
  it('names each action after one entry, even when two have the same description', async () => {
    const again = { ...RENT, id: 'again', date: '2026-04-20' }
    stubServer({
      ...HOME,
      'GET /transactions?month=2026-04': { ...SHEET, transactions: [RENT, again] },
    })
    renderApp('/')

    const names = (await screen.findAllByRole('button', { name: /Aluguel/ })).map((button) =>
      button.getAttribute('aria-label'),
    )
    expect(names).not.toHaveLength(0)
    expect(new Set(names).size).toBe(names.length)
  })

  it('is created in cents and opens its month', async () => {
    const sent = stubServer({ ...HOME, 'POST /transactions': RENT })
    renderApp('/')

    await userEvent.click(await screen.findByRole('button', { name: ENTRY_TEXTS.add }))
    const dialog = await screen.findByRole('dialog', { name: ENTRY_TEXTS.add })
    await userEvent.type(within(dialog).getByLabelText(FIELD_LABELS.description), 'Cinema')
    await userEvent.type(within(dialog).getByLabelText(FIELD_LABELS.amount_cents), '1.045,5')
    await userEvent.selectOptions(within(dialog).getByLabelText(FIELD_LABELS.category), 'lazer')
    const date = within(dialog).getByLabelText(FIELD_LABELS.date)
    await userEvent.clear(date)
    await userEvent.type(date, '2026-03-20')
    await userEvent.click(within(dialog).getByRole('button', { name: FORM_TEXTS.save }))

    expect(await screen.findByText(ENTRY_TEXTS.empty)).toBeVisible()
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
    expect(sent.find(({ method }) => method === 'POST')?.body).toEqual({
      description: 'Cinema',
      category: 'lazer',
      direction: 'saida',
      amount_cents: 104_550,
      date: '2026-03-20',
      note: '',
    })
  })

  it('comes in when the category is only for income, until the person says otherwise', async () => {
    stubServer(HOME)
    renderApp('/')
    await userEvent.click(await screen.findByRole('button', { name: ENTRY_TEXTS.add }))
    const dialog = within(await screen.findByRole('dialog', { name: ENTRY_TEXTS.add }))
    const category = dialog.getByLabelText(FIELD_LABELS.category)
    const direction = dialog.getByLabelText(FIELD_LABELS.direction)

    await userEvent.selectOptions(category, 'salario')
    expect(direction).toHaveValue('entrada')
    await userEvent.selectOptions(category, 'lazer')
    expect(direction).toHaveValue('saida')

    await userEvent.selectOptions(direction, 'entrada')
    await userEvent.selectOptions(category, 'moradia')
    expect(direction).toHaveValue('entrada')
  })

  it('is sent again with the same key, and shows what the first attempt recorded', async () => {
    let sheet: object = SHEET
    const sent = stubServer({
      ...HOME,
      'GET /transactions?month=2026-04': () => sheet,
      'POST /transactions': () => {
        // It was recorded, but the answer got lost.
        sheet = { ...SHEET, transactions: [...SHEET.transactions, CINEMA], count: 3 }
        return problem(502, 'service_unavailable')
      },
    })
    renderApp('/')
    await userEvent.click(await screen.findByRole('button', { name: ENTRY_TEXTS.add }))
    const dialog = within(screen.getByRole('dialog'))
    await userEvent.type(dialog.getByLabelText(FIELD_LABELS.description), CINEMA.description)
    await userEvent.type(dialog.getByLabelText(FIELD_LABELS.amount_cents), '45')
    const save = dialog.getByRole('button', { name: FORM_TEXTS.save })

    await userEvent.click(save)
    expect(await dialog.findByRole('alert')).toBeVisible()
    expect(await screen.findByRole('row', { name: /Cinema/ })).toBeVisible()
    await userEvent.click(save)
    await waitFor(() => expect(attempts(sent)).toHaveLength(2))

    const [first, second] = attempts(sent)
    expect(first?.key).toBeDefined()
    expect(second?.key).toBe(first?.key)
  })

  it('gives the focus back to the button when a person gives up', async () => {
    stubServer(HOME)
    renderApp('/')
    const add = await screen.findByRole('button', { name: ENTRY_TEXTS.add })

    await userEvent.click(add)
    await userEvent.click(screen.getByRole('button', { name: FORM_TEXTS.cancel }))

    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
    expect(add).toHaveFocus()
  })

  it('offers no removed category, unless the entry already has it', async () => {
    const old = { ...RENT, category: 'custom-1' }
    stubServer({ ...HOME, 'GET /transactions?month=2026-04': { ...SHEET, transactions: [old] } })
    renderApp('/')

    await userEvent.click(await screen.findByRole('button', { name: ENTRY_TEXTS.add }))
    const adding = within(screen.getByRole('dialog'))
    expect(adding.queryByRole('option', { name: /Antiga/ })).not.toBeInTheDocument()
    await userEvent.click(adding.getByRole('button', { name: FORM_TEXTS.cancel }))

    await userEvent.click(screen.getByRole('button', { name: /^Editar Aluguel,/ }))
    expect(
      within(screen.getByRole('dialog')).getByLabelText(FIELD_LABELS.category),
    ).toHaveDisplayValue(/Antiga \(excluída\)/)
  })

  it('can be the start of another one', async () => {
    const sent = stubServer({
      ...HOME,
      'POST /transactions': new Response('{}', { status: 201 }),
    })
    renderApp('/')

    await userEvent.click(await screen.findByRole('button', { name: /^Editar Aluguel,/ }))
    await userEvent.click(screen.getByRole('button', { name: ENTRY_TEXTS.copy }))

    const dialog = within(screen.getByRole('dialog', { name: ENTRY_TEXTS.add }))
    const day = dialog.getByLabelText(FIELD_LABELS.date)
    expect(day).toHaveFocus()
    expect(dialog.queryByRole('button', { name: ENTRY_TEXTS.copy })).not.toBeInTheDocument()
    fireEvent.change(day, { target: { value: '2026-05-06' } })
    await userEvent.click(dialog.getByRole('button', { name: FORM_TEXTS.save }))

    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
    const { id: _, ...copied } = RENT
    expect(attempts(sent)).toMatchObject([
      { path: '/transactions', body: { ...copied, date: '2026-05-06' } },
    ])
    expect(sent.some(({ method }) => method === 'PUT')).toBe(false)
  })

  it('repeats an entry every month, without a second one in its month', async () => {
    const sent = stubServer({ ...HOME, 'POST /recurring': new Response(null, { status: 201 }) })
    renderApp('/')

    await userEvent.click(await screen.findByRole('button', { name: /^Editar Aluguel,/ }))
    await userEvent.click(screen.getByRole('button', { name: COMMITMENT_TEXTS.repeat }))
    const dialog = within(screen.getByRole('dialog', { name: COMMITMENT_TEXTS.addRecurring }))
    expect(dialog.getByLabelText(FIELD_LABELS.day)).toHaveValue(Number(RENT.date.slice(-2)))
    await userEvent.click(dialog.getByRole('button', { name: FORM_TEXTS.save }))

    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
    expect(sent.find(({ method }) => method === 'POST')).toMatchObject({
      path: '/recurring',
      body: { description: 'Aluguel', amount_cents: 150_000, source: 'rent' },
    })
  })

  it('repeats what the person was typing', async () => {
    const sent = stubServer({ ...HOME, 'POST /recurring': new Response(null, { status: 201 }) })
    renderApp('/')

    await userEvent.click(await screen.findByRole('button', { name: /^Editar Aluguel,/ }))
    const amount = screen.getByLabelText(FIELD_LABELS.amount_cents)
    await userEvent.clear(amount)
    await userEvent.type(amount, 'mil')
    await userEvent.click(screen.getByRole('button', { name: COMMITMENT_TEXTS.repeat }))
    expect(amount).toBeInvalid()
    await userEvent.clear(amount)
    await userEvent.type(amount, '1.600,00')
    fireEvent.change(screen.getByLabelText(FIELD_LABELS.date), { target: { value: '2026-04-09' } })
    await userEvent.click(screen.getByRole('button', { name: COMMITMENT_TEXTS.repeat }))
    await userEvent.click(screen.getByRole('button', { name: FORM_TEXTS.save }))

    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
    expect(sent.find(({ method }) => method === 'POST')?.body).toMatchObject({
      amount_cents: 160_000,
      day: 9,
      source: 'rent',
    })
  })

  it('marks what is wrong before and after asking the server', async () => {
    const sent = stubServer({
      ...HOME,
      'PUT /transactions/rent': problem(422, 'invalid_value', ['date']),
    })
    renderApp('/')

    await userEvent.click(await screen.findByRole('button', { name: /^Editar Aluguel,/ }))
    const amount = screen.getByLabelText(FIELD_LABELS.amount_cents)
    expect(amount).toHaveValue('1.500,00')
    await userEvent.clear(amount)
    await userEvent.type(amount, 'mil')
    await userEvent.click(screen.getByRole('button', { name: FORM_TEXTS.save }))
    expect(amount).toBeInvalid()
    expect(sent.filter(({ method }) => method === 'PUT')).toHaveLength(0)

    await userEvent.clear(amount)
    await userEvent.type(amount, '10')
    await userEvent.click(screen.getByRole('button', { name: FORM_TEXTS.save }))
    expect(await screen.findByRole('alert')).toHaveTextContent(ERROR_TEXTS['invalid_value'] ?? '')
    expect(within(screen.getByRole('dialog')).getByLabelText(FIELD_LABELS.date)).toBeInvalid()
    expect(amount).toBeValid()
  })

  it('is only deleted after a confirmation', async () => {
    let isDeleted = false
    const sent = stubServer({
      ...HOME,
      'GET /transactions?month=2026-04': () => (isDeleted ? EMPTY_SHEET : SHEET),
      'POST /transactions/delete': () => {
        isDeleted = true
        return new Response(null, { status: 204 })
      },
    })
    renderApp('/')

    await userEvent.click(await screen.findByRole('button', { name: /^Excluir Aluguel,/ }))
    expect(sent.some(({ method }) => method === 'POST')).toBe(false)
    const dialog = screen.getByRole('dialog', { name: ENTRY_TEXTS.deleteTitle })
    await userEvent.click(within(dialog).getByRole('button', { name: FORM_TEXTS.delete }))

    await waitFor(() => expect(screen.getByText(ENTRY_TEXTS.empty)).toBeVisible())
  })

  it('comes back after it is deleted, even when it was the last one', async () => {
    let isDeleted = false
    let answer = problem(409, 'month_closed')
    stubServer({
      ...HOME,
      'GET /transactions?month=2026-04': () =>
        isDeleted ? { ...EMPTY_SHEET, month: '2026-04' } : SHEET,
      'POST /transactions/delete': () => {
        isDeleted = true
        return new Response(null, { status: 204 })
      },
      'POST /transactions/restore': () => {
        isDeleted = !answer.ok
        return answer
      },
    })
    renderApp('/')
    await userEvent.click(await screen.findByRole('button', { name: /^Excluir Aluguel,/ }))
    const dialog = screen.getByRole('dialog', { name: ENTRY_TEXTS.deleteTitle })
    await userEvent.click(within(dialog).getByRole('button', { name: FORM_TEXTS.delete }))

    const undo = await screen.findByRole('button', { name: ENTRY_TEXTS.undo })
    expect(screen.getByText(ENTRY_TEXTS.deleted('Aluguel'))).toBeVisible()
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
    await userEvent.click(undo)
    expect(await screen.findByRole('alert')).toHaveTextContent(ERROR_TEXTS['month_closed'] ?? '')

    answer = new Response(null, { status: 204 })
    await userEvent.click(undo)
    expect(await screen.findByRole('button', { name: /^Excluir Aluguel,/ })).toBeVisible()
    expect(undo).not.toBeInTheDocument()
  })

  it('comes back when its month went away with it', async () => {
    let isDeleted = false
    const old = { ...CINEMA, date: '2026-03-10' }
    const march = { ...EMPTY_SHEET, transactions: [old], count: 1 }
    stubServer({
      ...HOME,
      'GET /months': () => ({
        current: '2026-04',
        months: isDeleted ? ['2026-04'] : ['2026-04', '2026-03'],
      }),
      'GET /transactions?month=2026-03': () => (isDeleted ? EMPTY_SHEET : march),
      'POST /transactions/delete': () => {
        isDeleted = true
        return new Response(null, { status: 204 })
      },
      'POST /transactions/restore': () => {
        isDeleted = false
        return new Response(null, { status: 204 })
      },
    })
    renderApp('/')
    const month = await screen.findByLabelText(HOME_TEXTS.month)
    await userEvent.selectOptions(month, '2026-03')
    await userEvent.click(await screen.findByRole('button', { name: /^Excluir Cinema,/ }))
    const dialog = screen.getByRole('dialog', { name: ENTRY_TEXTS.deleteTitle })
    await userEvent.click(within(dialog).getByRole('button', { name: FORM_TEXTS.delete }))

    expect(await screen.findByRole('button', { name: /^Excluir Aluguel,/ })).toBeVisible()
    await userEvent.click(await screen.findByRole('button', { name: ENTRY_TEXTS.undo }))
    expect(await screen.findByRole('button', { name: /^Excluir Cinema,/ })).toBeVisible()
    expect(screen.queryByRole('button', { name: ENTRY_TEXTS.undo })).not.toBeInTheDocument()
  })
})
