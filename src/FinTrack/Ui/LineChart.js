const FULL_PERCENT = 100

/** How far the pointer is from the left side of the chart, in percent of its width. */
export const pointedImpl = (event) => () => {
  const { left, width } = event.currentTarget.getBoundingClientRect()
  return width === 0 ? 0 : ((event.clientX - left) / width) * FULL_PERCENT
}
