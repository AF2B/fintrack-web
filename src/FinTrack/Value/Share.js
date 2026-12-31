const LOCALE = 'pt-BR'
const BASIS_POINTS_PER_WHOLE = 10_000

const share = new Intl.NumberFormat(LOCALE, { style: 'percent', maximumFractionDigits: 1 })
const change = new Intl.NumberFormat(LOCALE, {
  style: 'percent',
  maximumFractionDigits: 1,
  signDisplay: 'exceptZero',
})

export const scaled = (fraction) => BigInt(Math.round(fraction * BASIS_POINTS_PER_WHOLE))

export const formatImpl = (basisPoints) =>
  share.format(Number(basisPoints) / BASIS_POINTS_PER_WHOLE)

export const formatChangeImpl = (basisPoints) =>
  change.format(Number(basisPoints) / BASIS_POINTS_PER_WHOLE)
