import { screen, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { FIELD_LABELS, FIELD_PROBLEMS } from '../src/constants/fields'
import { PATHS } from '../src/constants/paths'
import {
  CHANGE_LABELS,
  CHANGE_LIMITS,
  CHANGE_PROBLEMS,
  SIMULATION_TEXTS,
} from '../src/constants/simulation'
import { type ChangeKind, useScenario } from '../src/hooks/useSimulation'
import { today } from '../src/lib/format'
import { renderApp } from './renderApp'
import { COMMITMENTS, GOALS } from './samples'
import { problem, type SentRequest, stubServer } from './server'

const SUMMARY = { income_cents: 0, expense_cents: 0, balance_cents: 0, spending_rate_bp: 0 }

const outlook = (accumulated: readonly number[], negative: string | null, average: number) => ({
  starting_cents: 0,
  months: accumulated.map((cents, index) => ({
    month: `2026-0${index + 4}`,
    summary: SUMMARY,
    accumulated_cents: cents,
  })),
  average_cents: average,
  lowest_cents: Math.min(...accumulated),
  negative_month: negative,
})

const SIMULATION = {
  living_cents: 120_000,
  current: outlook([100_000, 200_000], null, 100_000),
  changed: outlook([50_000, -10_000], '2026-05', -5_000),
  cards: [
    {
      account: 'card',
      name: 'Cartão',
      due_on: '2026-05-05',
      current_cents: 7_000,
      changed_cents: 32_000,
    },
  ],
}

const SERVER = {
  ...COMMITMENTS,
  'GET /goals': GOALS,
  'POST /months/simulation': SIMULATION,
}

beforeEach(() => useScenario.setState(useScenario.getInitialState()))

describe('simulator', () => {
  it('shows what is on its way before any change', async () => {
    const sent = stubServer({ ...SERVER, 'POST /months/simulation': { ...SIMULATION, cards: [] } })
    renderApp(PATHS.simulation)

    const result = await screen.findByRole('region', { name: SIMULATION_TEXTS.result })
    expect(within(result).getByRole('row', { name: /Menor saldo/ })).toHaveTextContent(
      /^Menor saldoR\$\s1\.000,00$/,
    )
    expect(screen.getByText(SIMULATION_TEXTS.noChanges)).toBeVisible()
    expect(screen.queryByRole('region', { name: SIMULATION_TEXTS.cards })).toBeNull()
    expect(lastScenario(sent)).toEqual({
      months: 12,
      purchases: [],
      monthly: [],
      recurring: [],
      settlements: [],
    })
  })

  it('compares both futures, the statements and the goals once something is bought', async () => {
    const sent = stubServer(SERVER)
    renderApp(PATHS.simulation)
    const dialog = await openDialog('purchase')
    await userEvent.type(dialog.getByLabelText(FIELD_LABELS.description), 'Celular')
    await userEvent.type(dialog.getByLabelText(FIELD_LABELS.amount_cents), '3000')
    await userEvent.clear(dialog.getByLabelText(FIELD_LABELS.installments))
    await userEvent.type(dialog.getByLabelText(FIELD_LABELS.installments), '12')
    await submit(dialog)

    expect(await screen.findByText('Celular')).toBeVisible()
    expect(screen.getByText(/^R\$\s3\.000,00 em 12x/)).toBeVisible()
    expect(await screen.findByRole('row', { name: /Fica no vermelho em Nunca maio de 2026/ }))
    expect(screen.getByRole('row', { name: /^Cartão 05\/05\/2026 R\$\s70,00 R\$\s320,00$/ }))
    expect(await screen.findByText(SIMULATION_TEXTS.goalsLate)).toBeVisible()
    expect(lastScenario(sent)).toMatchObject({
      purchases: [{ amount_cents: 300_000, installments: 12, date: today() }],
    })
  })

  it('ends a recurring entry when its new amount is empty', async () => {
    const sent = stubServer(SERVER)
    renderApp(PATHS.simulation)
    const dialog = await openDialog('recurring')
    await dialog.findByLabelText(FIELD_LABELS.recurring)
    await submit(dialog)

    expect(await screen.findByText(/^Acaba em/)).toBeVisible()
    expect(lastScenario(sent)).toMatchObject({ recurring: [{ amount_cents: 0 }] })
  })

  it('keeps one settlement of each plan, the last one', async () => {
    const sent = stubServer(SERVER)
    renderApp(PATHS.simulation)
    for (const amount of ['100', '90']) {
      // oxlint-disable-next-line no-await-in-loop -- one dialog after the other
      const dialog = await openDialog('settlement')
      // oxlint-disable-next-line no-await-in-loop -- one dialog after the other
      await userEvent.type(await dialog.findByLabelText(SIMULATION_TEXTS.settlementAmount), amount)
      // oxlint-disable-next-line no-await-in-loop -- one dialog after the other
      await submit(dialog)
    }

    expect(lastScenario(sent)).toMatchObject({ settlements: [{ amount_cents: 9_000 }] })
  })

  it('refuses an income that ends before it starts', async () => {
    stubServer(SERVER)
    renderApp(PATHS.simulation)
    const dialog = await openDialog('monthly')
    await userEvent.type(dialog.getByLabelText(FIELD_LABELS.description), 'Freela')
    await userEvent.type(dialog.getByLabelText(FIELD_LABELS.amount_cents), '500')
    await userEvent.type(dialog.getByLabelText(FIELD_LABELS.last_month), '2020-01')
    await submit(dialog)

    expect(dialog.getByText(String(FIELD_PROBLEMS.last_month))).toBeVisible()
  })

  // Firefox shows the field as text: only the pattern tells a month from another number.
  it('only accepts a month that exists', async () => {
    stubServer(SERVER)
    renderApp(PATHS.simulation)
    const dialog = await openDialog('monthly')
    const pattern = dialog.getByLabelText(FIELD_LABELS.last_month).getAttribute('pattern')
    const isAccepted = (text: string) => new RegExp(`^(?:${pattern})$`, 'v').test(text)

    expect(['2026-01', '2026-10', '2026-12'].every(isAccepted)).toBe(true)
    expect(['2026-00', '2026-13', '2026-1', '26-01'].some(isAccepted)).toBe(false)
  })

  it('refuses an expense that is all in the past', async () => {
    stubServer(SERVER)
    renderApp(PATHS.simulation)
    const dialog = await openDialog('monthly')
    await userEvent.type(dialog.getByLabelText(FIELD_LABELS.description), 'Curso')
    await userEvent.type(dialog.getByLabelText(FIELD_LABELS.amount_cents), '500')
    const first = dialog.getByLabelText(FIELD_LABELS.first_month)
    await userEvent.clear(first)
    await userEvent.type(first, '2020-01')
    await userEvent.type(dialog.getByLabelText(FIELD_LABELS.last_month), '2020-02')
    await submit(dialog)

    expect(dialog.getByText(String(FIELD_PROBLEMS.first_month))).toBeVisible()
  })

  it('changes the daily spending, and takes the usual one back', async () => {
    stubServer({
      ...SERVER,
      'POST /months/simulation': () => ({
        ...SIMULATION,
        living_cents: useScenario.getState().livingCents ?? SIMULATION.living_cents,
      }),
    })
    renderApp(PATHS.simulation)
    await typeLiving('50')
    expect(await screen.findByText(/R\$\s50,00 por mês de gasto/)).toBeVisible()
    await typeLiving('')
    expect(await screen.findByText(/R\$\s1\.200,00 por mês de gasto/)).toBeVisible()
  })

  it('marks the change that no longer applies', async () => {
    const { add } = useScenario.getState()
    add('Curso', { kind: 'settlement', planId: 'plan', amountCents: 1 })
    add('Sofá', { kind: 'settlement', planId: 'gone', amountCents: 1 })
    stubServer({
      ...SERVER,
      'POST /months/simulation': problem(422, 'invalid_value', ['settlements[1]']),
    })
    renderApp(PATHS.simulation)

    const mark = await screen.findByText(CHANGE_PROBLEMS.refused)
    expect(mark.closest('li')).toHaveTextContent('Sofá')
  })

  it('says that a change after the period does nothing', async () => {
    const { add } = useScenario.getState()
    const purchase = { kind: 'purchase', amountCents: 1, installments: 1, account: '' } as const
    add('Celular', { ...purchase, date: '2999-01-01' })
    stubServer(SERVER)
    renderApp(PATHS.simulation)
    expect(await screen.findByText(CHANGE_PROBLEMS.late)).toBeVisible()
  })

  it('moves a purchase that got old to today', async () => {
    const purchase = { kind: 'purchase', amountCents: 1, installments: 1, account: '' } as const
    useScenario.getState().add('Celular', { ...purchase, date: '2020-01-01' })
    const sent = stubServer(SERVER)
    renderApp(PATHS.simulation)
    await screen.findByRole('region', { name: SIMULATION_TEXTS.result })
    expect(lastScenario(sent)).toMatchObject({ purchases: [{ date: today() }] })
  })

  it('stops at the number of changes that the ledger accepts', async () => {
    const { add } = useScenario.getState()
    for (let count = 0; count < CHANGE_LIMITS.ofKind; count += 1) {
      add('Curso', { kind: 'settlement', planId: String(count), amountCents: 1 })
    }
    stubServer(SERVER)
    renderApp(PATHS.simulation)
    expect(await screen.findByRole('button', { name: CHANGE_LABELS.settlement })).toBeDisabled()
    expect(screen.getByRole('button', { name: CHANGE_LABELS.purchase })).toBeEnabled()
  })

  it('still lets a change be removed when the ledger refuses the scenario', async () => {
    useScenario.getState().add('Curso', { kind: 'settlement', planId: 'gone', amountCents: 1 })
    const sent = stubServer({
      ...SERVER,
      'POST /months/simulation': () =>
        useScenario.getState().changes.length > 0 ? problem(409, 'nothing_ahead') : SIMULATION,
    })
    renderApp(PATHS.simulation)
    await screen.findByRole('alert')

    await userEvent.click(screen.getByRole('button', { name: SIMULATION_TEXTS.removeOf('Curso') }))

    expect(await screen.findByRole('region', { name: SIMULATION_TEXTS.result })).toBeVisible()
    expect(lastScenario(sent)).toMatchObject({ settlements: [] })
  })
})

type DialogQueries = ReturnType<typeof within>

async function openDialog(kind: ChangeKind): Promise<DialogQueries> {
  await userEvent.click(await screen.findByRole('button', { name: CHANGE_LABELS[kind] }))
  return within(screen.getByRole('dialog'))
}

async function submit(dialog: DialogQueries): Promise<void> {
  await userEvent.click(dialog.getByRole('button', { name: SIMULATION_TEXTS.add }))
}

async function typeLiving(amount: string): Promise<void> {
  await userEvent.click(await screen.findByRole('button', { name: SIMULATION_TEXTS.changeLiving }))
  const dialog = within(screen.getByRole('dialog'))
  const field = dialog.getByLabelText(FIELD_LABELS.amount_cents)
  await userEvent.clear(field)
  if (amount !== '') {
    await userEvent.type(field, amount)
  }
  await submit(dialog)
}

function lastScenario(sent: readonly SentRequest[]): unknown {
  return sent.findLast(({ path }) => path === '/months/simulation')?.body
}
