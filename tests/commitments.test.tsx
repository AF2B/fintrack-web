import { screen, waitFor, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { ACCOUNT_TEXTS } from '../src/constants/accounts'
import { COMMITMENT_TEXTS } from '../src/constants/commitments'
import { FIELD_LABELS, FORM_TEXTS } from '../src/constants/fields'
import { HOME_TEXTS } from '../src/constants/home'
import { PATHS } from '../src/constants/paths'
import { ERROR_TEXTS } from '../src/constants/remote'
import { useMonthChoice } from '../src/hooks/useMonth'
import { renderApp } from './renderApp'
import { COMMITMENTS, PLANS, RECURRING } from './samples'
import { problem, stubServer } from './server'

const NO_CONTENT = new Response(null, { status: 204 })

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))

describe('installments', () => {
  it('shows what is left to pay', async () => {
    stubServer(COMMITMENTS)
    renderApp(PATHS.commitments)

    const row = await screen.findByRole('row', { name: /Curso/ })
    expect(row).toHaveTextContent('1 de 3 pagas')
    expect(row).toHaveTextContent('maio de 2026')
    expect(row).toHaveTextContent(/R\$\s666,67/)
    expect(screen.getByLabelText(COMMITMENT_TEXTS.totals)).toHaveTextContent('Próximos 3 meses')
  })

  it('names the account of a plan and of a recurring entry', async () => {
    const card = { id: 'card', name: 'Cartão', initial_cents: 0, removed: false, balance_cents: 0 }
    const [plan] = PLANS.plans
    const [item] = RECURRING
    stubServer({
      ...COMMITMENTS,
      'GET /accounts': [card],
      'GET /installment-plans': { ...PLANS, plans: [{ ...plan, account: 'card' }] },
      'GET /recurring': [{ ...item, account: 'card' }],
    })
    renderApp(PATHS.commitments)

    expect(await screen.findByRole('row', { name: /Curso.*Cartão/ })).toBeVisible()
    expect(await screen.findByRole('row', { name: /Internet.*Cartão/ })).toBeVisible()
  })

  it('does not call an account removed when the accounts could not be read', async () => {
    const [plan] = PLANS.plans
    stubServer({
      ...COMMITMENTS,
      'GET /accounts': problem(500, 'internal'),
      'GET /installment-plans': { ...PLANS, plans: [{ ...plan, account: 'card' }] },
    })
    renderApp(PATHS.commitments)

    expect(await screen.findByRole('row', { name: /Curso/ })).toBeVisible()
    expect(screen.queryByText(ACCOUNT_TEXTS.unknown)).not.toBeInTheDocument()
  })

  it('splits a purchase', async () => {
    const sent = stubServer({
      ...COMMITMENTS,
      'GET /installment-plans': { ...PLANS, plans: [] },
      'POST /installment-plans': new Response(null, { status: 201 }),
    })
    renderApp(PATHS.commitments)

    expect(await screen.findByText(COMMITMENT_TEXTS.noPlans)).toBeVisible()
    await userEvent.click(screen.getByRole('button', { name: COMMITMENT_TEXTS.addPlan }))
    const dialog = within(screen.getByRole('dialog'))
    await userEvent.type(dialog.getByLabelText(FIELD_LABELS.description), 'Curso')
    await userEvent.type(dialog.getByLabelText(COMMITMENT_TEXTS.totalAmount), '1000')
    const count = dialog.getByLabelText(FIELD_LABELS.installments)
    await userEvent.clear(count)
    await userEvent.type(count, '3')
    await userEvent.click(dialog.getByRole('button', { name: FORM_TEXTS.save }))

    expect(await screen.findByText(COMMITMENT_TEXTS.noPlans)).toBeVisible()
    expect(sent.find(({ method }) => method === 'POST')).toMatchObject({
      path: '/installment-plans',
      body: { description: 'Curso', amount_cents: 100_000, installments: 3, date: '2026-04-01' },
      key: expect.any(String) as string,
    })
  })

  it.each([
    { action: COMMITMENT_TEXTS.anticipate, method: 'POST', path: '/anticipate?remaining=2' },
    { action: COMMITMENT_TEXTS.settle, method: 'POST', path: '/settle' },
    { action: FORM_TEXTS.delete, method: 'DELETE', path: '' },
  ])('asks before: $action', async ({ action, method, path }) => {
    const address = `/installment-plans/course${path}`
    const sent = stubServer({ ...COMMITMENTS, [`${method} ${address}`]: NO_CONTENT })
    renderApp(PATHS.commitments)

    await userEvent.click(await screen.findByRole('button', { name: `${action} Curso` }))
    expect(sent.every((request) => request.method === 'GET')).toBe(true)
    const dialog = within(screen.getByRole('dialog'))
    await userEvent.click(dialog.getByRole('button', { name: action }))

    expect(sent).toContainEqual({ method, path: address, body: undefined })
  })

  it('anticipates again only what was on the screen', async () => {
    let plans: object = PLANS
    const sent = stubServer({
      ...COMMITMENTS,
      'GET /installment-plans': () => plans,
      'POST /installment-plans/course/anticipate?remaining=2': () => {
        // It was recorded, but the answer got lost.
        plans = { ...PLANS, plans: [{ ...PLANS.plans[0], paid_count: 2, remaining_count: 1 }] }
        return problem(502, 'service_unavailable')
      },
    })
    renderApp(PATHS.commitments)
    const name = `${COMMITMENT_TEXTS.anticipate} Curso`
    await userEvent.click(await screen.findByRole('button', { name }))
    const dialog = within(screen.getByRole('dialog'))
    const confirm = dialog.getByRole('button', { name: COMMITMENT_TEXTS.anticipate })

    await userEvent.click(confirm)
    expect(await screen.findByText('2 de 3 pagas')).toBeInTheDocument()
    await userEvent.click(confirm)

    await waitFor(() => {
      const paths = sent.filter(({ method }) => method === 'POST').map(({ path }) => path)
      expect(paths).toEqual(Array(2).fill('/installment-plans/course/anticipate?remaining=2'))
    })
  })

  it('says when there is nothing ahead', async () => {
    stubServer({
      ...COMMITMENTS,
      'POST /installment-plans/course/settle': problem(409, 'nothing_ahead'),
    })
    renderApp(PATHS.commitments)

    await userEvent.click(await screen.findByRole('button', { name: 'Quitar Curso' }))
    const dialog = within(screen.getByRole('dialog'))
    await userEvent.click(dialog.getByRole('button', { name: COMMITMENT_TEXTS.settle }))
    expect(await dialog.findByRole('alert')).toHaveTextContent(ERROR_TEXTS['nothing_ahead'] ?? '')
  })
})

describe('recurring', () => {
  it('tells what every month has at least', async () => {
    stubServer(COMMITMENTS)
    renderApp(PATHS.commitments)

    const totals = await screen.findByLabelText(COMMITMENT_TEXTS.everyMonth)
    expect(totals).toHaveTextContent(/Sobra por mêsR\$\s4\.880,00/)
    expect(totals).toHaveTextContent(/Sai por mêsR\$\s120,00/)
  })

  it('creates the entries of the month, and says when there was nothing to create', async () => {
    let created = 1
    const sent = stubServer({
      ...COMMITMENTS,
      'POST /recurring/internet/apply?month=2026-04': () => ({ created }),
      'POST /recurring/apply?month=2026-04': () => ({ created }),
    })
    renderApp(PATHS.commitments)

    const row = await screen.findByRole('row', { name: /Internet/ })
    expect(row).toHaveTextContent('Dia 5')
    expect(row).toHaveTextContent(COMMITMENT_TEXTS.never)
    await userEvent.click(screen.getByRole('button', { name: 'Lançar Internet' }))
    expect(await screen.findByText(COMMITMENT_TEXTS.applied(1))).toBeVisible()

    created = 0
    await userEvent.click(screen.getByRole('button', { name: COMMITMENT_TEXTS.applyAll }))
    expect(await screen.findByText(COMMITMENT_TEXTS.applied(0))).toBeVisible()
    expect(sent.filter(({ method }) => method === 'POST')).toHaveLength(2)
  })

  it('forgets the result when another month is chosen', async () => {
    stubServer({ ...COMMITMENTS, 'POST /recurring/apply?month=2026-04': { created: 1 } })
    renderApp(PATHS.commitments)
    await userEvent.click(await screen.findByRole('button', { name: COMMITMENT_TEXTS.applyAll }))
    expect(await screen.findByText(COMMITMENT_TEXTS.applied(1))).toBeVisible()

    await userEvent.selectOptions(screen.getByLabelText(HOME_TEXTS.month), 'março de 2026')

    expect(screen.queryByText(COMMITMENT_TEXTS.applied(1))).not.toBeInTheDocument()
  })

  it('explains why a closed month takes nothing', async () => {
    stubServer({
      ...COMMITMENTS,
      'POST /recurring/apply?month=2026-04': problem(409, 'month_closed'),
    })
    renderApp(PATHS.commitments)

    await userEvent.click(await screen.findByRole('button', { name: COMMITMENT_TEXTS.applyAll }))
    expect(await screen.findByRole('alert')).toHaveTextContent(ERROR_TEXTS['month_closed'] ?? '')
  })

  it.each([
    { button: COMMITMENT_TEXTS.addRecurring, method: 'POST', path: '/recurring', prior: '' },
    {
      button: 'Editar Internet',
      method: 'PUT',
      path: '/recurring/internet',
      prior: 'Internet',
    },
  ])('is saved: $button', async ({ button, method, path, prior }) => {
    const sent = stubServer({ ...COMMITMENTS, [`${method} ${path}`]: RECURRING[0] })
    renderApp(PATHS.commitments)

    await userEvent.click(await screen.findByRole('button', { name: button }))
    const dialog = within(screen.getByRole('dialog'))
    const description = dialog.getByLabelText(FIELD_LABELS.description)
    expect(description).toHaveValue(prior)
    await userEvent.clear(description)
    await userEvent.type(description, 'Fibra')
    const amount = dialog.getByLabelText(FIELD_LABELS.amount_cents)
    await userEvent.clear(amount)
    await userEvent.type(amount, '99,90')
    const day = dialog.getByLabelText(FIELD_LABELS.day)
    await userEvent.clear(day)
    await userEvent.type(day, '31')
    await userEvent.click(dialog.getByRole('button', { name: FORM_TEXTS.save }))

    expect(sent.find((request) => request.method === method)).toEqual({
      method,
      path,
      body: {
        description: 'Fibra',
        category: 'moradia',
        direction: 'saida',
        amount_cents: 9990,
        note: '',
        day: 31,
      },
    })
  })

  it('is deleted after a confirmation', async () => {
    const sent = stubServer({ ...COMMITMENTS, 'DELETE /recurring/internet': NO_CONTENT })
    renderApp(PATHS.commitments)

    await userEvent.click(await screen.findByRole('button', { name: 'Excluir Internet' }))
    const dialog = within(screen.getByRole('dialog'))
    await userEvent.click(dialog.getByRole('button', { name: FORM_TEXTS.delete }))
    expect(sent).toContainEqual({
      method: 'DELETE',
      path: '/recurring/internet',
      body: undefined,
    })
  })
})
