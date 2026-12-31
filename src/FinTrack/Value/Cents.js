const LOCALE = 'pt-BR'
const CENTS_PER_REAL = 100
const CENT_DIGITS = 2
const AMOUNT_PATTERN = /^(?<reais>\d+|\d{1,3}(?:\.\d{3})+)(?:,(?<cents>\d{1,2}))?$/

const currency = new Intl.NumberFormat(LOCALE, { style: 'currency', currency: 'BRL' })
const decimal = new Intl.NumberFormat(LOCALE, { minimumFractionDigits: CENT_DIGITS })

export const readImpl = (typed) => {
  const groups = AMOUNT_PATTERN.exec(typed.replace('R$', '').trim())?.groups
  if (groups === undefined) {
    return null
  }
  const digits = groups.reais.replaceAll('.', '') + (groups.cents ?? '').padEnd(CENT_DIGITS, '0')
  // The services refuse what JSON cannot hold exactly.
  return Number.isSafeInteger(Number(digits)) ? BigInt(digits) : null
}

export const formatImpl = (cents) => currency.format(Number(cents) / CENTS_PER_REAL)

export const writeImpl = (cents) => decimal.format(Number(cents) / CENTS_PER_REAL)
