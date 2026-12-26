import { getJson } from './client'
import { type Json, list, record, text, whole } from './decode'

/** What a unit cost in a store. */
export type Price = {
  readonly amountCents: number
  readonly store: string
  readonly date: string
}

/** Something that a person buys, whatever the store. */
export type Product = {
  readonly description: string
  readonly unit: string
  /** On how many days it was bought. */
  readonly days: number
  readonly first: Price
  readonly latest: Price
  readonly cheapest: Price
  readonly changeBp: number
}

/** The same purchase, before and now. */
export type Basket = {
  /** How many products it has. Zero is nothing to compare. */
  readonly count: number
  readonly beforeCents: number
  readonly nowCents: number
  readonly changeBp: number
}

/** How much what a person buys costs over time. */
export type Prices = { readonly basket: Basket; readonly products: readonly Product[] }

/** Compares the prices of the last 12 months. */
export async function fetchPrices(signal: AbortSignal): Promise<Prices> {
  const source = record(await getJson('/transactions/prices', signal), 'prices')
  const basket = record(source['basket'], 'basket')
  return {
    basket: {
      count: whole(basket, 'count'),
      beforeCents: whole(basket, 'before_cents'),
      nowCents: whole(basket, 'now_cents'),
      changeBp: whole(basket, 'change_bp'),
    },
    products: list(source['products'], 'products', parseProduct),
  }
}

function parseProduct(value: unknown): Product {
  const source = record(value, 'product')
  return {
    description: text(source, 'description'),
    unit: text(source, 'unit'),
    days: whole(source, 'days'),
    first: parsePrice(source, 'first'),
    latest: parsePrice(source, 'latest'),
    cheapest: parsePrice(source, 'cheapest'),
    changeBp: whole(source, 'change_bp'),
  }
}

function parsePrice(product: Json, name: string): Price {
  const source = record(product[name], name)
  return {
    amountCents: whole(source, 'amount_cents'),
    store: text(source, 'store'),
    date: text(source, 'date'),
  }
}
