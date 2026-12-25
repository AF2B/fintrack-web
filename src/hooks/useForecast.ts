import {
  fetchForecast,
  fetchUpcoming,
  type ForecastMonth,
  type Upcoming,
  type UpcomingExpense,
} from '../lib/api/forecast'
import { type Remote, useRemote } from './useRemote'

export type { ForecastMonth, UpcomingExpense }

/** Loads the balance of the next months. */
export function useForecast(): Remote<readonly ForecastMonth[]> {
  return useRemote(['forecast'], fetchForecast)
}

/** Loads the expenses of the next days. */
export function useUpcoming(): Remote<Upcoming> {
  return useRemote(['upcoming'], fetchUpcoming)
}
