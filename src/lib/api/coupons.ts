import { getJson, sendJson } from './client'
import { type Json, list, optional, record, text, whole } from './decode'
import { fetchSuggestion } from './suggestion'
import { parseTransaction, type Transaction } from './transactions'

/** Line of a coupon. */
export type CouponItem = {
  readonly description: string
  /** Code that only the store understands. */
  readonly code: string
  /** In ten-thousandths of the unit. */
  readonly quantityE4: number
  readonly unit: string
  readonly unitPriceCents: number
  readonly totalCents: number
}

/** What was bought, as the store declared it. */
export type Coupon = {
  readonly accessKey: string
  readonly store: string
  readonly date: string
  readonly totalCents: number
  readonly items: readonly CouponItem[]
}

/** Coupon that was read, and what the ledger knows about it. Nothing is recorded. */
export type ReviewedCoupon = {
  readonly coupon: Coupon
  /** Entry that already has this coupon. */
  readonly recorded: Transaction | undefined
  /** Expenses that may be the same purchase, the closest first. */
  readonly similar: readonly Transaction[]
  /** Category that the store suggests. */
  readonly category: string | undefined
}

/** Reads the coupon at the address of its QR code. */
export async function readCouponLink(link: string): Promise<ReviewedCoupon> {
  return review(await sendJson('POST', '/coupons/link', { link }))
}

/** Reads the coupon of a saved page, or of the XML of the purchase. */
export async function readCouponFile(file: File): Promise<ReviewedCoupon> {
  return review(await sendJson('POST', '/coupons/file', file))
}

/** Records what was bought with an entry, in place of any other coupon. */
export async function saveCoupon(id: string, coupon: Coupon): Promise<void> {
  await sendJson('PUT', couponPath(id), couponBody(coupon))
}

/** Reads what was bought with an entry. */
export async function fetchCoupon(id: string, signal: AbortSignal): Promise<Coupon> {
  return parseCoupon(await getJson(couponPath(id), signal))
}

/** Forgets what was bought with an entry. The entry stays. */
export async function removeCoupon(id: string): Promise<void> {
  await sendJson('DELETE', couponPath(id))
}

async function review(answer: unknown): Promise<ReviewedCoupon> {
  const coupon = parseCoupon(answer)
  const { signal } = new AbortController() // a coupon that was read is worth waiting for
  const query = new URLSearchParams({
    key: coupon.accessKey,
    total_cents: String(coupon.totalCents),
    date: coupon.date,
  })
  const [matches, suggestion] = await Promise.all([
    getJson(`/transactions/coupon-matches?${query}`, signal),
    fetchSuggestion(coupon.store, signal).catch(() => undefined), // it only helps
  ])
  const source = record(matches, 'coupon matches')
  return {
    coupon,
    recorded: optional(source, 'recorded', (from, name) => parseTransaction(from[name])),
    similar: list(source['similar'], 'similar', parseTransaction),
    category: suggestion?.direction === 'saida' ? suggestion.category : undefined,
  }
}

function couponPath(id: string): string {
  return `/transactions/${id}/coupon`
}

function couponBody(coupon: Coupon): Json {
  return {
    access_key: coupon.accessKey,
    store: coupon.store,
    date: coupon.date,
    total_cents: coupon.totalCents,
    items: coupon.items.map((item) => ({
      description: item.description,
      code: item.code,
      quantity_e4: item.quantityE4,
      unit: item.unit,
      unit_price_cents: item.unitPriceCents,
      total_cents: item.totalCents,
    })),
  }
}

function parseCoupon(value: unknown): Coupon {
  const source = record(value, 'coupon')
  return {
    accessKey: text(source, 'access_key'),
    store: text(source, 'store'),
    date: text(source, 'date'),
    totalCents: whole(source, 'total_cents'),
    items: list(source['items'], 'items', parseItem),
  }
}

function parseItem(value: unknown): CouponItem {
  const source = record(value, 'item')
  return {
    description: text(source, 'description'),
    code: text(source, 'code'),
    quantityE4: whole(source, 'quantity_e4'),
    unit: text(source, 'unit'),
    unitPriceCents: whole(source, 'unit_price_cents'),
    totalCents: whole(source, 'total_cents'),
  }
}
