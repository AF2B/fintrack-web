const LOCALE = 'pt-BR'
const QUANTITY_SCALE = 10_000
const QUANTITY_DIGITS = 4

const MAXIMUM_UNITS = 100_000
const QUANTITY_PATTERN = /^(?<units>\d{1,6})(?:[.,](?<parts>\d{1,4}))?$/

const decimal = new Intl.NumberFormat(LOCALE, { maximumFractionDigits: QUANTITY_DIGITS })

export const readImpl = (typed) => {
  const groups = QUANTITY_PATTERN.exec(typed.trim())?.groups
  if (groups === undefined) {
    return null
  }
  const quantity = Number(groups.units + (groups.parts ?? '').padEnd(QUANTITY_DIGITS, '0'))
  return quantity > 0 && quantity <= MAXIMUM_UNITS * QUANTITY_SCALE ? BigInt(quantity) : null
}

export const formatImpl = (quantity) => decimal.format(Number(quantity) / QUANTITY_SCALE)
