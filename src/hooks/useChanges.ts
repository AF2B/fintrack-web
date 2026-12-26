import { type Changes, fetchChanges } from '../lib/api/changes'
import { type Remote, useRemote } from './useRemote'

export type { Changes }

/** Loads how the expenses of a month changed since the month before. */
export function useChanges(month: string): Remote<Changes> {
  return useRemote(['changes', month], (signal) => fetchChanges(month, signal))
}
