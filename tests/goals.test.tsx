import { screen, waitFor, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { describe, expect, it } from 'vitest'

import { FILE_TEXTS } from '../src/constants/files'
import { FIELD_LABELS, FIELD_PROBLEMS, FORM_TEXTS } from '../src/constants/fields'
import { GOAL_STATUS_LABELS, GOAL_TEXTS } from '../src/constants/goals'
import { PATHS } from '../src/constants/paths'
import { ERROR_TEXTS } from '../src/constants/remote'
import { watchSavedFiles } from './files'
import { renderApp } from './renderApp'
import { BUDGETS, GOALS, HOME, TRIP } from './samples'
import { problem, stubServer } from './server'

const PAGE = {
  'GET /goals': GOALS,
  'GET /months': HOME['GET /months'],
  'GET /budgets/2026-04': BUDGETS,
}

describe('goals', () => {
  it('shows how each one is going', async () => {
    stubServer(PAGE)
    renderApp(PATHS.goals)

    const card = await screen.findByRole('article', { name: 'Viagem' })
    expect(card).toHaveTextContent(GOAL_STATUS_LABELS.at_risk)
    expect(card).toHaveTextContent(/R\$\s600,00 de R\$\s6\.000,00/)
    expect(card).toHaveTextContent('10%')
    expect(card).toHaveTextContent('dezembro de 2027')
    expect(card).toHaveTextContent('março de 2029')
    expect(screen.getByLabelText(GOAL_TEXTS.totals)).toHaveTextContent('0 de 1')
  })

  it('needs no deadline nor monthly amount', async () => {
    const open = { ...TRIP, deadline: null, projected_month: null, monthly_cents: 0 }
    stubServer({ ...PAGE, 'GET /goals': { ...GOALS, goals: [open] } })
    renderApp(PATHS.goals)

    const card = await screen.findByRole('article', { name: 'Viagem' })
    expect(card).toHaveTextContent(GOAL_TEXTS.noDeadline)
    expect(card).toHaveTextContent(GOAL_TEXTS.noProjection)
    expect(card).not.toHaveTextContent(GOAL_TEXTS.required)
  })

  it('takes no money once it is completed', async () => {
    const done = { ...TRIP, status: 'completed', remaining_cents: 0 }
    stubServer({ ...PAGE, 'GET /goals': { ...GOALS, goals: [done] } })
    renderApp(PATHS.goals)

    expect(await screen.findByRole('article', { name: 'Viagem' })).toBeVisible()
    expect(screen.queryByRole('button', { name: 'Aportar Viagem' })).not.toBeInTheDocument()
  })

  it('is created with empty amounts as zero', async () => {
    const sent = stubServer({ ...PAGE, 'POST /goals': TRIP })
    renderApp(PATHS.goals)

    await userEvent.click(await screen.findByRole('button', { name: GOAL_TEXTS.add }))
    const dialog = within(screen.getByRole('dialog'))
    await userEvent.type(dialog.getByLabelText(FIELD_LABELS.name), 'Reserva')
    const target = dialog.getByLabelText(FIELD_LABELS.target_cents)
    await userEvent.type(target, 'muito')
    await userEvent.click(dialog.getByRole('button', { name: FORM_TEXTS.save }))
    expect(target).toBeInvalid()

    await userEvent.clear(target)
    await userEvent.type(target, '10.000')
    await userEvent.click(dialog.getByRole('button', { name: FORM_TEXTS.save }))
    const created = sent.find(({ method }) => method === 'POST')
    expect(created?.key).toBeDefined()
    expect(created?.body).toEqual({
      name: 'Reserva',
      kind: 'reserva',
      target_cents: 1_000_000,
      saved_cents: 0,
      monthly_cents: 0,
      deadline: null,
    })
  })

  it('tells which saved amount was seen, even after another one arrives', async () => {
    let list = GOALS
    const sent = stubServer({
      ...PAGE,
      'GET /goals': () => list,
      'PUT /goals/trip': problem(409, 'goal_changed'),
    })
    renderApp(PATHS.goals)
    await userEvent.click(await screen.findByRole('button', { name: 'Editar Viagem' }))
    const dialog = within(screen.getByRole('dialog'))
    const save = dialog.getByRole('button', { name: FORM_TEXTS.save })

    // Another tab puts money in the goal.
    list = { ...GOALS, goals: [{ ...TRIP, saved_cents: 90_000 }] }
    await userEvent.click(save)
    expect(await dialog.findByRole('alert')).toHaveTextContent(ERROR_TEXTS['goal_changed'] ?? '-')
    await waitFor(() =>
      expect(screen.getByRole('article', { name: 'Viagem' })).toHaveTextContent(/R\$\s900,00/),
    )
    await userEvent.click(save)

    const bodies = sent.filter(({ method }) => method === 'PUT').map(({ body }) => body)
    expect(bodies).toHaveLength(2)
    for (const body of bodies) {
      expect(body).toMatchObject({ saved_cents: 60_000, seen_saved_cents: 60_000 })
    }
  })

  it('explains what is wrong with a plan', async () => {
    stubServer({ ...PAGE, 'PUT /goals/trip': problem(422, 'invalid_value', ['deadline']) })
    renderApp(PATHS.goals)

    await userEvent.click(await screen.findByRole('button', { name: 'Editar Viagem' }))
    await userEvent.click(screen.getByRole('button', { name: FORM_TEXTS.save }))
    expect(await screen.findByText(FIELD_PROBLEMS.deadline ?? '')).toBeVisible()
  })

  it('lists the contributions, and takes one back after a confirmation', async () => {
    let contributions = [
      { id: 'second', amount_cents: 5000, date: '2026-04-10' },
      { id: 'first', amount_cents: 20_000, date: '2026-03-10' },
    ]
    const sent = stubServer({
      ...PAGE,
      'GET /goals/trip/contributions': () => contributions,
      'DELETE /goals/trip/contributions/second': () => {
        contributions = contributions.slice(1)
        return new Response(null, { status: 204 })
      },
    })
    renderApp(PATHS.goals)

    await userEvent.click(
      await screen.findByRole('button', { name: GOAL_TEXTS.contributionsOf('Viagem') }),
    )
    await userEvent.click(
      await screen.findByRole('button', { name: /Excluir o aporte de .*10\/04/ }),
    )
    expect(sent.some(({ method }) => method === 'DELETE')).toBe(false)
    const question = within(
      screen.getByRole('dialog', { name: GOAL_TEXTS.deleteContributionTitle }),
    )
    await userEvent.click(question.getByRole('button', { name: FORM_TEXTS.delete }))

    await waitFor(() => expect(screen.queryByText('10/04/2026')).not.toBeInTheDocument())
    expect(screen.getByRole('row', { name: /10\/03\/2026/ })).toBeVisible()
    expect(screen.getByRole('dialog')).toHaveFocus()
  })

  it('repeats a contribution that failed with the same identifier', async () => {
    const sent = stubServer(PAGE)
    renderApp(PATHS.goals)

    await userEvent.click(await screen.findByRole('button', { name: 'Aportar Viagem' }))
    const dialog = within(screen.getByRole('dialog'))
    expect(dialog.getByLabelText(FIELD_LABELS.amount_cents)).toHaveValue('200,00')
    await userEvent.click(dialog.getByRole('button', { name: FORM_TEXTS.save }))
    expect(await dialog.findByRole('alert')).toBeVisible()
    await userEvent.click(dialog.getByRole('button', { name: FORM_TEXTS.save }))
    expect(await dialog.findByRole('alert')).toBeVisible()

    const attempts = sent.filter(({ method }) => method === 'PUT')
    expect(attempts).toHaveLength(2)
    expect(attempts[0]).toEqual(attempts[1])
    expect(attempts[0]).toMatchObject({ body: { amount_cents: 20_000 } })
  })
})

describe('file', () => {
  const FILE = new File(['sheet'], 'metas.xlsx')

  it('lists every line to fix, then accepts the file', async () => {
    let answer = problem(422, 'invalid_value', undefined, [
      { sheet: 'Metas', line: 4, column: 'Valor alvo' },
      { sheet: 'Envelopes', line: 9, column: 'Mês' },
    ])
    const sent = stubServer({ ...PAGE, 'POST /goals/file': () => answer })
    renderApp(PATHS.goals)

    await userEvent.click(await screen.findByRole('button', { name: FILE_TEXTS.importSheet }))
    const send = screen.getByRole('button', { name: FILE_TEXTS.send })
    expect(send).toBeDisabled()
    await userEvent.upload(screen.getByLabelText(FILE_TEXTS.file), FILE)
    await userEvent.click(send)
    const alert = await screen.findByRole('alert')
    expect(alert).toHaveTextContent('Metas · linha 4 · Valor alvo')
    expect(alert).toHaveTextContent('Envelopes · linha 9 · Mês')

    answer = new Response(null, { status: 204 })
    await userEvent.click(send)
    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
    expect(sent.find(({ method }) => method === 'POST')?.body).toBe(FILE)
  })

  it('is saved with its name, or says why not', async () => {
    let answer = new Response('sheet')
    stubServer({ ...PAGE, 'GET /goals/file': () => answer })
    const names = watchSavedFiles()
    renderApp(PATHS.goals)

    const button = await screen.findByRole('button', { name: FILE_TEXTS.exportSheet })
    await userEvent.click(button)
    await waitFor(() => expect(names).toEqual([GOAL_TEXTS.fileName]))

    answer = problem(502, 'service_unavailable')
    await userEvent.click(button)
    expect(await screen.findByRole('alert')).toBeVisible()
    expect(names).toHaveLength(1)
  })
})
