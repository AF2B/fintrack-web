import { screen, waitFor, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { ENTRY_TEXTS } from '../src/constants/entries'
import { FORM_TEXTS } from '../src/constants/fields'
import { useMonthChoice } from '../src/hooks/useMonth'
import { renderApp } from './renderApp'
import { EMPTY_SHEET, HOME, RENT, SHEET } from './samples'
import { stubServer } from './server'

const noContent = () => new Response(null, { status: 204 })

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))

describe('several entries', () => {
  it('move to a category together', async () => {
    const sent = stubServer({ ...HOME, 'POST /transactions/category': noContent })
    renderApp('/')

    await userEvent.click(await screen.findByRole('checkbox', { name: ENTRY_TEXTS.markAll }))
    expect(screen.getByText(ENTRY_TEXTS.marked(2))).toBeVisible()
    await userEvent.click(screen.getByRole('checkbox', { name: /Marcar Salário/ }))
    const move = screen.getByRole('button', { name: ENTRY_TEXTS.move })
    expect(move).toBeDisabled()
    await userEvent.selectOptions(screen.getByLabelText(ENTRY_TEXTS.moveTo), 'category:lazer')
    await userEvent.click(move)

    await waitFor(() => expect(move).not.toBeInTheDocument())
    expect(sent.find(({ method }) => method === 'POST')?.body).toEqual({
      ids: ['rent'],
      category: 'lazer',
    })
  })

  it('forget a failure once other entries are marked', async () => {
    stubServer({
      ...HOME,
      'POST /transactions/category': () => new Response(null, { status: 502 }),
    })
    renderApp('/')

    await userEvent.click(await screen.findByRole('checkbox', { name: ENTRY_TEXTS.markAll }))
    await userEvent.selectOptions(screen.getByLabelText(ENTRY_TEXTS.moveTo), 'category:lazer')
    await userEvent.click(screen.getByRole('button', { name: ENTRY_TEXTS.move }))
    expect(await screen.findByRole('alert')).toBeVisible()
    await userEvent.click(screen.getByRole('button', { name: ENTRY_TEXTS.unmark }))
    await userEvent.click(screen.getByRole('checkbox', { name: ENTRY_TEXTS.markAll }))

    expect(screen.getByText(ENTRY_TEXTS.marked(2))).toBeVisible()
    expect(screen.queryByRole('alert')).not.toBeInTheDocument()
  })

  it('are the ones that the question counted, even when the list changes behind it', async () => {
    let sheet: object = SHEET
    const sent = stubServer({
      ...HOME,
      'GET /transactions?month=2026-04': () => sheet,
      'POST /transactions/delete': () => {
        sheet = { ...SHEET, transactions: [RENT] } // removed from another device
        return new Response(null, { status: 502 })
      },
    })
    renderApp('/')
    await userEvent.click(await screen.findByRole('checkbox', { name: ENTRY_TEXTS.markAll }))
    await userEvent.click(screen.getByRole('button', { name: ENTRY_TEXTS.deleteMarked }))
    const dialog = screen.getByRole('dialog')
    const confirm = within(dialog).getByRole('button', { name: FORM_TEXTS.delete })

    await userEvent.click(confirm)
    expect(await screen.findByText(ENTRY_TEXTS.marked(1))).toBeInTheDocument()

    expect(dialog).toHaveTextContent(ENTRY_TEXTS.deleteManyQuestion(2))
    await userEvent.click(confirm)
    const last = sent.findLast(({ method }) => method === 'POST')
    expect(last?.body).toEqual({ ids: ['salary', 'rent'] })
  })

  it('are deleted and come back together', async () => {
    let isDeleted = false
    const sent = stubServer({
      ...HOME,
      'GET /transactions?month=2026-04': () =>
        isDeleted ? { ...EMPTY_SHEET, month: '2026-04' } : SHEET,
      'POST /transactions/delete': () => {
        isDeleted = true
        return noContent()
      },
      'POST /transactions/restore': () => {
        isDeleted = false
        return noContent()
      },
    })
    renderApp('/')

    await userEvent.click(await screen.findByRole('checkbox', { name: ENTRY_TEXTS.markAll }))
    await userEvent.click(screen.getByRole('button', { name: ENTRY_TEXTS.deleteMarked }))
    const dialog = screen.getByRole('dialog', { name: ENTRY_TEXTS.deleteTitle })
    await userEvent.click(within(dialog).getByRole('button', { name: FORM_TEXTS.delete }))
    expect(await screen.findByText(ENTRY_TEXTS.deletedMany(2))).toBeVisible()

    await userEvent.click(screen.getByRole('button', { name: ENTRY_TEXTS.undo }))
    expect(await screen.findByRole('checkbox', { name: ENTRY_TEXTS.markAll })).not.toBeChecked()
    const ids = { ids: ['salary', 'rent'] }
    expect(sent.filter(({ method }) => method === 'POST').map(({ body }) => body)).toEqual([
      ids,
      ids,
    ])
  })

  it('cannot be marked in a closed month', async () => {
    stubServer({ ...HOME, 'GET /transactions?month=2026-04': { ...SHEET, closed: true } })
    renderApp('/')

    await screen.findByText('Aluguel')
    expect(screen.queryByRole('checkbox')).not.toBeInTheDocument()
  })
})
