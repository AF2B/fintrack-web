import { screen, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { FILE_TEXTS } from '../src/constants/files'
import { HISTORY_TEXTS } from '../src/constants/history'
import { HOME_TEXTS } from '../src/constants/home'
import { PATHS } from '../src/constants/paths'
import { useMonthChoice } from '../src/hooks/useMonth'
import { renderApp } from './renderApp'
import { CATEGORIES, HISTORY, HOME, SHEET } from './samples'
import { problem, stubServer } from './server'

const PAGE = { 'GET /archives': HISTORY, 'GET /categories': CATEGORIES }
const noContent = () => new Response(null, { status: 204 })

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))

describe('history', () => {
  it('compares the months', async () => {
    stubServer(PAGE)
    renderApp(PATHS.history)

    const months = within(await screen.findByRole('region', { name: HISTORY_TEXTS.months }))
    expect(months.getByRole('row', { name: /janeiro de 2026/ })).toHaveTextContent(
      HOME_TEXTS.noIncome,
    )
    expect(months.getByRole('row', { name: /fevereiro de 2026/ })).toHaveTextContent('30%')
    const spending = within(screen.getByRole('region', { name: HISTORY_TEXTS.spendingByMonth }))
    const leisure = spending.getByRole('row', { name: /Lazer/ })
    expect(leisure).toHaveTextContent(/R\$\s1\.500,00—$/)
    expect(screen.getByRole('img', { name: HISTORY_TEXTS.accumulated })).toBeVisible()
  })

  it('compares the years once there are two', async () => {
    let history: object = HISTORY
    stubServer({ ...PAGE, 'GET /archives': () => history })
    const { unmount } = renderApp(PATHS.history)
    await screen.findByRole('region', { name: HISTORY_TEXTS.months })
    expect(screen.queryByRole('region', { name: HISTORY_TEXTS.years })).not.toBeInTheDocument()
    unmount()

    const [year] = HISTORY.years
    history = { ...HISTORY, years: [{ ...year, year: 2025, month_count: 12 }, year] }
    renderApp(PATHS.history)
    const years = within(await screen.findByRole('region', { name: HISTORY_TEXTS.years }))
    expect(years.getByRole('row', { name: /^2025 12/ })).toHaveTextContent(/R\$\s750,00$/)
  })

  it('removes an imported file, and never a closed month', async () => {
    const sent = stubServer({ ...PAGE, 'DELETE /archives/file': noContent })
    renderApp(PATHS.history)

    const removals = await screen.findAllByRole('button', { name: /^Remover/ })
    expect(removals.map((button) => button.getAttribute('aria-label'))).toEqual([
      'Remover banco.xlsx',
    ])
    await userEvent.click(screen.getByRole('button', { name: 'Remover banco.xlsx' }))
    const dialog = within(screen.getByRole('dialog'))
    await userEvent.click(dialog.getByRole('button', { name: HISTORY_TEXTS.remove }))
    expect(sent.map(({ method }) => method)).toContain('DELETE')
  })

  it('is cleared after a confirmation', async () => {
    let answer: unknown = HISTORY
    stubServer({
      ...PAGE,
      'GET /archives': () => answer,
      'DELETE /archives': () => {
        answer = { ...HISTORY, archives: [], months: [], spending: [], count: 0 }
        return noContent()
      },
    })
    renderApp(PATHS.history)

    await userEvent.click(await screen.findByRole('button', { name: HISTORY_TEXTS.clear }))
    await userEvent.click(screen.getByRole('button', { name: HISTORY_TEXTS.clearConfirm }))
    expect(await screen.findByText(HISTORY_TEXTS.empty)).toBeVisible()
  })

  it('receives several files at once', async () => {
    const sent = stubServer({ ...PAGE, 'POST /archives': noContent })
    renderApp(PATHS.history)

    await userEvent.click(await screen.findByRole('button', { name: FILE_TEXTS.importSheet }))
    const files = [new File(['a'], 'a.xlsx'), new File(['b'], 'b.xls'), new File(['c'], 'c.csv')]
    await userEvent.upload(screen.getByLabelText(FILE_TEXTS.file), files)
    await userEvent.click(screen.getByRole('button', { name: FILE_TEXTS.send }))

    const body = sent.find(({ method }) => method === 'POST')?.body
    expect(body).toBeInstanceOf(FormData)
    expect((body as FormData).getAll('files')).toHaveLength(files.length)
  })
})

describe('month', () => {
  it('is closed, and then can only be reopened', async () => {
    let closed = false
    stubServer({
      ...HOME,
      'GET /transactions?month=2026-04': () => ({ ...SHEET, closed }),
      'POST /months/2026-04/close': () => {
        closed = true
        return noContent()
      },
    })
    renderApp('/')

    await userEvent.click(await screen.findByRole('button', { name: HISTORY_TEXTS.close }))
    const dialog = within(screen.getByRole('dialog'))
    await userEvent.click(dialog.getByRole('button', { name: HISTORY_TEXTS.close }))

    expect(await screen.findByRole('button', { name: HISTORY_TEXTS.reopen })).toBeVisible()
    expect(screen.queryByRole('button', { name: /^Editar Aluguel,/ })).not.toBeInTheDocument()
  })

  it('says why it cannot be closed', async () => {
    stubServer({ ...HOME, 'POST /months/2026-04/close': problem(409, 'duplicate') })
    renderApp('/')

    await userEvent.click(await screen.findByRole('button', { name: HISTORY_TEXTS.close }))
    const dialog = within(screen.getByRole('dialog'))
    await userEvent.click(dialog.getByRole('button', { name: HISTORY_TEXTS.close }))
    expect(await dialog.findByRole('alert')).toBeVisible()
  })
})
