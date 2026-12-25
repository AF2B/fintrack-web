import { screen, waitFor, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { ERROR_TEXTS } from '../src/constants/remote'
import { FILE_TEXTS } from '../src/constants/files'
import { RECEIPT_TEXTS } from '../src/constants/receipts'
import { useMonthChoice } from '../src/hooks/useMonth'
import { renderApp } from './renderApp'
import { HOME, RENT, SHEET } from './samples'
import { stubServer } from './server'

const PROVED = {
  ...HOME,
  'GET /transactions?month=2026-04': {
    ...SHEET,
    transactions: [{ ...RENT, has_receipt: true }],
  },
}
const PATH = '/transactions/rent/receipt'
const noContent = () => new Response(null, { status: 204 })
const pdf = () => new File(['%PDF-1.7'], 'nota.pdf', { type: 'application/pdf' })

const refusal = (status: number, body: object) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/problem+json' },
  })

async function openDialog() {
  await userEvent.click(await screen.findByRole('button', { name: RECEIPT_TEXTS.of('Aluguel') }))
  return screen.getByRole('dialog', { name: RECEIPT_TEXTS.title })
}

async function send(dialog: HTMLElement, file: File) {
  await userEvent.upload(within(dialog).getByLabelText(FILE_TEXTS.file), file)
  await userEvent.click(within(dialog).getByRole('button', { name: FILE_TEXTS.send }))
}

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))

describe('receipt of an entry', () => {
  it('is attached as it is when it is a PDF', async () => {
    const sent = stubServer({ ...HOME, [`PUT ${PATH}`]: noContent })
    renderApp('/')

    const dialog = await openDialog()
    expect(screen.queryByRole('link', { name: RECEIPT_TEXTS.viewOf('Aluguel') })).toBeNull()
    await send(dialog, pdf())
    await waitFor(() => expect(dialog).not.toBeInTheDocument())
    expect(sent.some(({ method }) => method === 'PUT')).toBe(true)
  })

  it('opens in another tab', async () => {
    stubServer(PROVED)
    renderApp('/')

    const link = await screen.findByRole('link', { name: RECEIPT_TEXTS.viewOf('Aluguel') })
    expect(link).toHaveAttribute('href', `/api${PATH}`)
    expect(link).toHaveAttribute('target', '_blank')
  })

  it('is removed only after a confirmation', async () => {
    const sent = stubServer({ ...PROVED, [`DELETE ${PATH}`]: noContent })
    renderApp('/')

    const dialog = await openDialog()
    await userEvent.click(within(dialog).getByRole('button', { name: RECEIPT_TEXTS.remove }))
    expect(sent.some(({ method }) => method === 'DELETE')).toBe(false)
    const question = screen.getByText(RECEIPT_TEXTS.removeQuestion).closest('dialog')
    await userEvent.click(
      within(question as HTMLElement).getByRole('button', { name: RECEIPT_TEXTS.remove }),
    )
    await waitFor(() => expect(sent.some(({ method }) => method === 'DELETE')).toBe(true))
  })

  it.each([
    [422, { code: 'invalid_value', fields: ['receipt'] }, RECEIPT_TEXTS.refused],
    [409, { code: 'receipts_full' }, ERROR_TEXTS['receipts_full']],
  ])('tells why it was refused with %i', async (status, body, message) => {
    stubServer({ ...HOME, [`PUT ${PATH}`]: refusal(status, body) })
    renderApp('/')

    const dialog = await openDialog()
    await send(dialog, pdf())
    expect(await within(dialog).findByText(message ?? '')).toBeVisible()
  })
})
