import { screen, waitFor, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { ACCOUNT_TEXTS } from '../src/constants/accounts'
import { BATCH_TEXTS, REVIEW_PAGE_SIZE } from '../src/constants/batch'
import { FILE_TEXTS } from '../src/constants/files'
import { ERROR_TEXTS } from '../src/constants/remote'
import { useMonthChoice } from '../src/hooks/useMonth'
import { renderApp } from './renderApp'
import { HOME } from './samples'
import { problem, stubServer } from './server'

const REVIEW = 'POST /transactions/review'
const BATCH = 'POST /transactions/batch'

const COFFEE = {
  description: 'PIX JOANA',
  category: 'lazer',
  direction: 'saida',
  amount_cents: 1000,
  date: '2026-03-10',
  note: '',
  closed: false,
}
const AGAIN = { ...COFFEE, date: '2026-03-11' }
const REPEATED = { ...COFFEE, description: 'HORTIFRUTI', date: '2026-04-01', repeats: 'Feira' }
const CLOSED = { ...COFFEE, description: 'ANTIGO', date: '2026-02-01', closed: true }

const BANK = { id: 'bank', name: 'Banco', initial_cents: 0, balance_cents: 0, removed: false }

const noContent = () => new Response(null, { status: 204 })

/** Opens the review of a file whose entries are these. */
async function review(
  entries: readonly object[],
  answer: unknown = noContent,
  accounts: readonly object[] = [],
  others: Record<string, unknown> = {},
) {
  const sent = stubServer({
    ...HOME,
    'GET /accounts': accounts,
    [REVIEW]: { entries },
    [BATCH]: answer,
    ...others,
  })
  renderApp('/')
  await userEvent.click(await screen.findByRole('button', { name: BATCH_TEXTS.import }))
  await userEvent.upload(screen.getByLabelText(FILE_TEXTS.file), new File(['a'], 'banco.csv'))
  await userEvent.click(screen.getByRole('button', { name: BATCH_TEXTS.review }))
  await screen.findByRole('heading', { name: BATCH_TEXTS.reviewTitle })
  return { sent, dialog: within(screen.getByRole('dialog')) }
}

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))

describe('review of a file', () => {
  it('leaves out what is repeated or closed, and records the rest', async () => {
    const { sent, dialog } = await review([CLOSED, COFFEE, AGAIN, REPEATED])

    expect(dialog.getByText(BATCH_TEXTS.repeated(1))).toBeVisible()
    expect(dialog.getByText(BATCH_TEXTS.closed(1))).toBeVisible()
    expect(dialog.getByText(BATCH_TEXTS.repeats('Feira'))).toBeVisible()
    expect(dialog.getByRole('checkbox', { name: /ANTIGO/ })).toBeDisabled()
    expect(dialog.getByRole('checkbox', { name: /HORTIFRUTI/ })).not.toBeChecked()
    await userEvent.click(dialog.getByRole('button', { name: BATCH_TEXTS.save(2) }))

    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
    const { repeats: _, closed: __, ...body } = { ...COFFEE, repeats: undefined }
    const request = sent.find(({ path }) => path === '/transactions/batch')
    expect(request?.body).toEqual({ entries: [body, { ...body, date: AGAIN.date }] })
    expect(request?.key).toBeDefined()
    expect(useMonthChoice.getState().chosen).toBe('2026-03')
  })

  it('gives a category to every line with the same description', async () => {
    const { sent, dialog } = await review([COFFEE, AGAIN, REPEATED])

    const [first] = dialog.getAllByRole('combobox', { name: /PIX JOANA/ })
    await userEvent.selectOptions(first as HTMLElement, '🏠 Moradia')
    await userEvent.click(dialog.getByRole('checkbox', { name: /HORTIFRUTI/ }))
    await userEvent.click(dialog.getByRole('button', { name: BATCH_TEXTS.save(3) }))

    const request = sent.find(({ path }) => path === '/transactions/batch')
    expect(request?.body).toMatchObject({
      entries: [{ category: 'moradia' }, { category: 'moradia' }, { category: 'lazer' }],
    })
  })

  it('keeps the account that the file names, until another is chosen for all', async () => {
    const inBank = { ...COFFEE, account: BANK.id }
    const { sent, dialog } = await review([inBank, AGAIN], problem(409, 'month_closed'), [BANK])

    const choice = await dialog.findByLabelText(ACCOUNT_TEXTS.ofStatement)
    expect(choice).toHaveDisplayValue(ACCOUNT_TEXTS.fromFile)
    expect(dialog.getAllByRole('row')[1]).toHaveTextContent(BANK.name)
    const save = dialog.getByRole('button', { name: BATCH_TEXTS.save(2) })
    await userEvent.click(save)
    await userEvent.selectOptions(choice, ACCOUNT_TEXTS.none)
    expect(dialog.getAllByRole('row')[1]).not.toHaveTextContent(BANK.name)
    await userEvent.click(save)
    await userEvent.selectOptions(choice, BANK.name)
    await userEvent.click(save)

    const accounts = sent
      .filter(({ path }) => path === '/transactions/batch')
      .map(({ body }) => (body as { entries: { account?: string }[] }).entries)
      .map((entries) => entries.map(({ account }) => account))
    expect(accounts).toEqual([
      [BANK.id, undefined],
      [undefined, undefined],
      [BANK.id, BANK.id],
    ])
  })

  it('creates an account that only the file knows, for every entry that names it', async () => {
    const entries = [
      {
        ...COFFEE,
        note: 'obs · Conta no arquivo: Nubank',
        unknown_account: { name: 'Nubank', note: 'obs' },
      },
      { ...AGAIN, note: 'Conta no arquivo: nubank', unknown_account: { name: 'nubank', note: '' } },
    ]
    const { sent, dialog } = await review(entries, noContent, [BANK], {
      'POST /accounts': { id: 'nubank' },
    })

    const create = { name: BATCH_TEXTS.createAccount('Nubank') }
    await userEvent.click(dialog.getByRole('button', create))
    await waitFor(() => expect(dialog.queryByRole('button', create)).not.toBeInTheDocument())
    expect(dialog.getByLabelText(ACCOUNT_TEXTS.ofStatement)).toHaveDisplayValue(
      ACCOUNT_TEXTS.fromFile,
    )
    await userEvent.click(dialog.getByRole('button', { name: BATCH_TEXTS.save(2) }))

    await waitFor(() => expect(sent.some(({ path }) => path === '/transactions/batch')).toBe(true))
    expect(sent.find(({ path }) => path === '/accounts')).toBeDefined()
    expect(sent.find(({ path }) => path === '/transactions/batch')).toMatchObject({
      body: {
        entries: [
          { account: 'nubank', note: 'obs' },
          { account: 'nubank', note: '' },
        ],
      },
    })
  })

  it('does not offer the account of the file when it names none', async () => {
    const { dialog } = await review([COFFEE], noContent, [BANK])

    const choice = await dialog.findByLabelText(ACCOUNT_TEXTS.ofStatement)
    expect(choice).toHaveDisplayValue(ACCOUNT_TEXTS.none)
    expect(dialog.queryByRole('option', { name: ACCOUNT_TEXTS.fromFile })).not.toBeInTheDocument()
  })

  it('marks every line, never one of a closed month', async () => {
    const { dialog } = await review([CLOSED, COFFEE, REPEATED])

    await userEvent.click(dialog.getByRole('checkbox', { name: BATCH_TEXTS.all }))
    expect(dialog.getByText(BATCH_TEXTS.count(2, 3))).toBeVisible()
    await userEvent.click(dialog.getByRole('checkbox', { name: BATCH_TEXTS.all }))
    expect(dialog.getByRole('button', { name: BATCH_TEXTS.save(0) })).toBeDisabled()
  })

  it('keeps the choices when the server refuses, and sends the same key again', async () => {
    const { sent, dialog } = await review([COFFEE], problem(409, 'month_closed'))

    const save = dialog.getByRole('button', { name: BATCH_TEXTS.save(1) })
    await userEvent.click(save)
    expect(await dialog.findByRole('alert')).toHaveTextContent(ERROR_TEXTS['month_closed'] ?? '')
    await userEvent.click(save)

    const keys = sent.filter(({ path }) => path === '/transactions/batch').map(({ key }) => key)
    expect(keys).toHaveLength(2)
    expect(new Set(keys).size).toBe(1)
  })

  it('shows a long file little by little, and records all of it', async () => {
    const extra = 5
    const { dialog } = await review(Array.from({ length: REVIEW_PAGE_SIZE + extra }, () => COFFEE))

    expect(dialog.getAllByRole('combobox')).toHaveLength(REVIEW_PAGE_SIZE)
    const total = REVIEW_PAGE_SIZE + extra
    expect(dialog.getByRole('button', { name: BATCH_TEXTS.save(total) })).toBeEnabled()
    await userEvent.click(dialog.getByRole('button', { name: BATCH_TEXTS.more(extra) }))
    expect(dialog.getAllByRole('combobox')).toHaveLength(total)
  })
})
