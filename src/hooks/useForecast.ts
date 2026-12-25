import {
  fetchForecast,
  fetchUpcoming,
  type ForecastMonth,
  type Upcoming,
} from '../lib/api/forecast'
import { type Remote, useRemote } from './useRemote'

export type { ForecastMonth, Upcoming }

/** Loads the balance of the next months. */
export function useForecast(): Remote<readonly ForecastMonth[]> {
  return useRemote(['forecast'], fetchForecast)
}

/** Loads what there is to pay in the next days. */
export function useUpcoming(): Remote<Upcoming> {
  return useRemote(['upcoming'], fetchUpcoming)
}
