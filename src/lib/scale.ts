const FULL_PERCENT = 100

/**
 * Places a value inside a range.
 *
 * @returns the distance from the start, in percent; the middle when the range is a
 *   single value
 */
export function toPercent(value: number, start: number, end: number): number {
  return start === end ? FULL_PERCENT / 2 : ((value - start) / (end - start)) * FULL_PERCENT
}

/** Returns the index of the position that is the closest to a target. */
export function nearestIndex(positions: readonly number[], target: number): number {
  let nearest = 0
  let shortest = Number.POSITIVE_INFINITY
  positions.forEach((position, index) => {
    const distance = Math.abs(position - target)
    if (distance < shortest) {
      shortest = distance
      nearest = index
    }
  })
  return nearest
}
