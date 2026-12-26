import { type Basket, fetchPrices, type Prices, type Product } from '../lib/api/prices'
import { type Remote, useRemote } from './useRemote'

export type { Basket, Prices, Product }

/** Loads the prices of what the person buys. */
export function usePrices(): Remote<Prices> {
  return useRemote(['prices'], fetchPrices)
}
