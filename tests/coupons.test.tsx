import { screen, waitFor, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'

import { COUPON_TEXTS } from '../src/constants/coupons'
import { FIELD_LABELS } from '../src/constants/fields'
import { FILE_TEXTS } from '../src/constants/files'
import { PATHS } from '../src/constants/paths'
import { PRICE_TEXTS } from '../src/constants/prices'
import { ERROR_TEXTS } from '../src/constants/remote'
import { useMonthChoice } from '../src/hooks/useMonth'
import { renderApp } from './renderApp'
import { HOME, RENT, SHEET } from './samples'
import { problem, type SentRequest, stubServer } from './server'

const LINK = 'https://www.fazenda.sp.gov.br/qrcode?p=synthetic'
const KEY = '1'.repeat(44)
const COUPON = {
  access_key: KEY,
  store: 'Mercado Azul',
  date: '2026-04-15',
  total_cents: 3320,
  items: [
    {
      description: 'Café 500g',
      code: '1',
      quantity_e4: 10_000,
      unit: 'UN',
      unit_price_cents: 2600,
      total_cents: 2600,
    },
    {
      description: 'Banana',
      code: '2',
      quantity_e4: 5580,
      unit: 'KG',
      unit_price_cents: 1290,
      total_cents: 720,
    },
  ],
}
const MATCHES = `GET /transactions/coupon-matches?key=${KEY}&total_cents=3320&date=2026-04-15`
const SERVER = {
  ...HOME,
  'POST /coupons/link': COUPON,
  'POST /coupons/file': COUPON,
  [MATCHES]: { recorded: null, similar: [] },
  'GET /categories/suggestion?description=Mercado+Azul': { category: 'lazer', direction: 'saida' },
  'POST /transactions': RENT,
  'PUT /transactions/rent/coupon': () => new Response(null, { status: 204 }),
}

const last = (sent: readonly SentRequest[], method: string, path: string) =>
  sent.findLast((request) => request.method === method && request.path === path)

async function openReader() {
  await userEvent.click(await screen.findByRole('button', { name: COUPON_TEXTS.title }))
  return within(screen.getByRole('dialog', { name: COUPON_TEXTS.title }))
}

async function readLink() {
  const reader = await openReader()
  await userEvent.type(reader.getByLabelText(FIELD_LABELS.link), LINK)
  await userEvent.click(reader.getByRole('button', { name: COUPON_TEXTS.read }))
  return reader
}

const findReview = async () =>
  within(await screen.findByRole('dialog', { name: COUPON_TEXTS.of(COUPON.store) }))

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))
afterEach(() => vi.unstubAllGlobals())

describe('fiscal coupon', () => {
  it('becomes an entry with every item', async () => {
    const sent = stubServer(SERVER)
    renderApp(PATHS.home)
    await readLink()

    const review = await findReview()
    expect(review.getByLabelText(FIELD_LABELS.description)).toHaveValue('Mercado Azul')
    expect(review.getByLabelText(FIELD_LABELS.category)).toHaveValue('lazer')
    await userEvent.click(review.getByText(COUPON_TEXTS.items(2)))
    expect(review.getByRole('row', { name: /Banana 0,558 KG/ })).toBeVisible()
    await userEvent.click(review.getByRole('button', { name: COUPON_TEXTS.save }))

    await waitFor(() => expect(screen.queryByRole('dialog')).toBeNull())
    const created = last(sent, 'POST', '/transactions')
    expect(created?.key).toBeDefined()
    expect(created?.body).toMatchObject({ amount_cents: 3320, date: '2026-04-15' })
    expect(last(sent, 'PUT', '/transactions/rent/coupon')?.body).toEqual(COUPON)
  })

  it('goes to the expense that the statement already brought', async () => {
    const sent = stubServer({ ...SERVER, [MATCHES]: { recorded: null, similar: [RENT] } })
    renderApp(PATHS.home)
    await readLink()

    const review = await findReview()
    expect(review.getByText(COUPON_TEXTS.similarNote)).toBeVisible()
    expect(review.queryByLabelText(FIELD_LABELS.amount_cents)).toBeNull()
    await userEvent.click(review.getByRole('button', { name: COUPON_TEXTS.save }))

    await waitFor(() => expect(last(sent, 'PUT', '/transactions/rent/coupon')).toBeDefined())
    expect(last(sent, 'POST', '/transactions')).toBeUndefined()
  })

  it('can still be a new expense when another one looks the same', async () => {
    stubServer({ ...SERVER, [MATCHES]: { recorded: null, similar: [RENT] } })
    renderApp(PATHS.home)
    await readLink()

    const review = await findReview()
    await userEvent.selectOptions(
      review.getByLabelText(FIELD_LABELS.transaction),
      COUPON_TEXTS.newEntry,
    )
    expect(review.getByLabelText(FIELD_LABELS.amount_cents)).toHaveValue('33,20')
  })

  it('only sends the items again when they fail after the entry was created', async () => {
    let attempts = 0
    const sent = stubServer({
      ...SERVER,
      'PUT /transactions/rent/coupon': () => {
        attempts += 1
        return attempts === 1 ? problem(500, 'internal_error') : new Response(null, { status: 204 })
      },
    })
    renderApp(PATHS.home)
    await readLink()
    const review = await findReview()
    await userEvent.click(review.getByRole('button', { name: COUPON_TEXTS.save }))

    expect(await review.findByText(COUPON_TEXTS.itemsLeft)).toBeVisible()
    expect(review.queryByLabelText(FIELD_LABELS.amount_cents)).toBeNull()
    await userEvent.click(review.getByRole('button', { name: COUPON_TEXTS.save }))

    await waitFor(() => expect(screen.queryByRole('dialog')).toBeNull())
    const created = sent.filter(({ method, path }) => method === 'POST' && path === '/transactions')
    expect(created).toHaveLength(1)
  })

  it('is never recorded twice', async () => {
    stubServer({ ...SERVER, [MATCHES]: { recorded: RENT, similar: [] } })
    renderApp(PATHS.home)
    await readLink()

    const review = await findReview()
    expect(review.getByText(COUPON_TEXTS.recorded('Aluguel', '06/04/2026'))).toBeVisible()
    expect(review.queryByRole('button', { name: COUPON_TEXTS.save })).toBeNull()
  })

  it('comes from a file when the tax office does not show it', async () => {
    stubServer({ ...SERVER, 'POST /coupons/link': problem(502, 'tax_office_unavailable') })
    renderApp(PATHS.home)
    const reader = await readLink()

    expect(await reader.findByText(ERROR_TEXTS['tax_office_unavailable'] ?? '')).toBeVisible()
    expect(reader.getByRole('link', { name: COUPON_TEXTS.openLink })).toHaveAttribute('href', LINK)
    const page = new File(['<html>'], 'cupom.html', { type: 'text/html' })
    await userEvent.upload(reader.getByLabelText(FILE_TEXTS.file), page)
    await userEvent.click(reader.getByRole('button', { name: FILE_TEXTS.send }))
    expect(await findReview()).toBeDefined()
  })

  it('never opens a link that is not of a coupon', async () => {
    stubServer({ ...SERVER, 'POST /coupons/link': problem(422, 'invalid_coupon_link') })
    renderApp(PATHS.home)
    const reader = await readLink()

    expect(await reader.findByText(ERROR_TEXTS['invalid_coupon_link'] ?? '')).toBeVisible()
    expect(reader.queryByRole('link')).toBeNull()
  })

  it('is found by the camera, which closes afterwards', async () => {
    const stop = stubCamera([[], [{ rawValue: '000201 payment' }], [{ rawValue: LINK }]])
    const sent = stubServer(SERVER)
    renderApp(PATHS.home)
    const reader = await openReader()
    await userEvent.click(reader.getByRole('button', { name: COUPON_TEXTS.openCamera }))

    expect(await findReview()).toBeDefined()
    expect(last(sent, 'POST', '/coupons/link')?.body).toEqual({ link: LINK })
    expect(stop).toHaveBeenCalledOnce()
  })

  it('closes the camera when the person leaves', async () => {
    const stop = stubCamera([])
    stubServer(SERVER)
    renderApp(PATHS.home)
    const reader = await openReader()
    await userEvent.click(reader.getByRole('button', { name: COUPON_TEXTS.openCamera }))
    await userEvent.click(reader.getByRole('button', { name: COUPON_TEXTS.closeCamera }))
    await waitFor(() => expect(stop).toHaveBeenCalledOnce())
  })

  it('shows its items on the entry, and can be removed', async () => {
    const sent = stubServer({
      ...SERVER,
      'GET /transactions?month=2026-04': {
        ...SHEET,
        transactions: [{ ...RENT, has_coupon: true }],
      },
      'GET /transactions/rent/coupon': COUPON,
      'DELETE /transactions/rent/coupon': () => new Response(null, { status: 204 }),
    })
    renderApp(PATHS.home)
    await userEvent.click(await screen.findByRole('button', { name: /^Ver itens de Aluguel/ }))
    expect(await screen.findByRole('row', { name: /Café 500g/ })).toBeVisible()

    await userEvent.click(screen.getByRole('button', { name: COUPON_TEXTS.remove }))
    const question = screen.getByRole('dialog', { name: COUPON_TEXTS.remove })
    await userEvent.click(within(question).getByRole('button', { name: COUPON_TEXTS.remove }))
    await waitFor(() => expect(last(sent, 'DELETE', '/transactions/rent/coupon')).toBeDefined())
  })
})

const price = (cents: number, store: string, date: string) => ({
  amount_cents: cents,
  store,
  date,
})

describe('prices', () => {
  const COFFEE = {
    description: 'Café 500g',
    unit: 'UN',
    days: 3,
    first: price(2000, 'Mercado Azul', '2026-01-10'),
    latest: price(2600, 'Mercado Azul', '2026-04-10'),
    cheapest: price(2400, 'Mercado Verde', '2026-02-10'),
    change_bp: 3000,
  }
  const BASKET = { count: 1, before_cents: 4000, now_cents: 5200, change_bp: 3000 }

  it('tells the inflation of the person and the cheapest store', async () => {
    stubServer({ ...SERVER, 'GET /transactions/prices': { basket: BASKET, products: [COFFEE] } })
    renderApp(PATHS.prices)

    expect(await screen.findByText(PRICE_TEXTS.explanation(1))).toBeVisible()
    expect(screen.getByRole('row', { name: /Café 500g.*\+30%.*Mercado Verde/ })).toBeVisible()
  })

  it.each([
    [[], PRICE_TEXTS.empty],
    [[COFFEE], PRICE_TEXTS.noBasket],
  ])('tells what is missing', async (products, message) => {
    const basket = { count: 0, before_cents: 0, now_cents: 0, change_bp: 0 }
    stubServer({ ...SERVER, 'GET /transactions/prices': { basket, products } })
    renderApp(PATHS.prices)
    expect(await screen.findByText(message)).toBeVisible()
  })
})

/** Camera that sees each list of codes in turn, and then nothing. */
function stubCamera(sights: { rawValue: string }[][]) {
  const stop = vi.fn<() => void>()
  vi.stubGlobal(
    'BarcodeDetector',
    class {
      detect = () => Promise.resolve(sights.shift() ?? [])
    },
  )
  vi.stubGlobal('navigator', {
    ...navigator,
    mediaDevices: { getUserMedia: () => Promise.resolve({ getTracks: () => [{ stop }] }) },
  })
  vi.spyOn(HTMLMediaElement.prototype, 'play').mockResolvedValue()
  return stop
}
