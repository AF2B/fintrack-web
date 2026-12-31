const LOCALE = 'pt-BR'
const QUANTITY_SCALE = 10_000
const QUANTITY_DIGITS = 4

const decimal = new Intl.NumberFormat(LOCALE, { maximumFractionDigits: QUANTITY_DIGITS })

export const formatImpl = (quantity) => decimal.format(Number(quantity) / QUANTITY_SCALE)
