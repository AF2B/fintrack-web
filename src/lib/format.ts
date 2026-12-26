const LOCALE = 'pt-BR'
const CENTS_PER_REAL = 100
const BASIS_POINTS_PER_WHOLE = 10_000
const QUANTITY_SCALE = 10_000
const MONTH_LENGTH = '2026-04'.length

/** A plain number of reais, such as `1.234,56` or `1234,5`. */
const AMOUNT_PATTERN = /^(?<reais>\d+|\d{1,3}(?:\.\d{3})+)(?:,(?<cents>\d{1,2}))?$/

const amountFormat = new Intl.NumberFormat(LOCALE, { style: 'currency', currency: 'BRL' })
const shareFormat = new Intl.NumberFormat(LOCALE, { style: 'percent', maximumFractionDigits: 1 })
const changeFormat = new Intl.NumberFormat(LOCALE, {
  style: 'percent',
  maximumFractionDigits: 1,
  signDisplay: 'exceptZero',
})
const quantityFormat = new Intl.NumberFormat(LOCALE, { maximumFractionDigits: 4 })
const dateFormat = new Intl.DateTimeFormat(LOCALE, { timeZone: 'UTC' })
const monthFormat = new Intl.DateTimeFormat(LOCALE, {
  month: 'long',
  year: 'numeric',
  timeZone: 'UTC',
})
const shortMonthFormat = new Intl.DateTimeFormat(LOCALE, {
  month: 'short',
  year: '2-digit',
  timeZone: 'UTC',
})

/** Writes cents as reais: `R$ 1.234,56`. */
export function formatCents(cents: number): string {
  return amountFormat.format(cents / CENTS_PER_REAL)
}

/** Writes basis points as a percentage: `12,3%`. */
export function formatShare(basisPoints: number): string {
  return shareFormat.format(basisPoints / BASIS_POINTS_PER_WHOLE)
}

/** Writes how much something changed, always with the sign: `+12,3%`. */
export function formatChange(basisPoints: number): string {
  return changeFormat.format(basisPoints / BASIS_POINTS_PER_WHOLE)
}

/** Writes a quantity given in ten-thousandths: `0,558`. */
export function formatQuantity(quantityE4: number): string {
  return quantityFormat.format(quantityE4 / QUANTITY_SCALE)
}

/** Writes an ISO date as `15/04/2026`. */
export function formatDate(date: string): string {
  return dateFormat.format(new Date(date))
}

/** Writes an ISO month as `abril de 2026`. */
export function formatMonth(month: string): string {
  return monthFormat.format(new Date(month))
}

/** Writes an ISO month as `abr. de 26`, for the axis of a chart. */
export function formatShortMonth(month: string): string {
  return shortMonthFormat.format(new Date(month))
}

/** Returns the day of the month of a date. */
export function dayOf(date: string): number {
  return Number(date.slice(date.lastIndexOf('-') + 1))
}

/** Returns the month of an ISO date. */
export function monthOf(date: string): string {
  return date.slice(0, MONTH_LENGTH)
}

/** Returns the ISO month that comes some months after another. */
export function addMonths(month: string, count: number): string {
  const date = new Date(month)
  date.setUTCMonth(date.getUTCMonth() + count)
  return monthOf(date.toISOString())
}

/** Day of today where the person is. */
export function today(now: Date = new Date()): string {
  return [
    now.getFullYear(),
    String(now.getMonth() + 1).padStart(2, '0'),
    String(now.getDate()).padStart(2, '0'),
  ].join('-')
}

/**
 * Reads an amount typed by a person, digit by digit: no decimal number is ever
 * involved.
 *
 * @returns the cents, or `undefined` when the text is not an amount
 */
export function parseCents(text: string): number | undefined {
  const groups = AMOUNT_PATTERN.exec(text.replace('R$', '').trim())?.groups
  if (groups === undefined) {
    return undefined
  }
  const reais = (groups['reais'] ?? '').replaceAll('.', '')
  const cents = Number(reais + (groups['cents'] ?? '').padEnd(2, '0'))
  return Number.isSafeInteger(cents) ? cents : undefined
}

/** Writes cents as a person types them, to fill a field: `1.234,56`. */
export function toAmountText(cents: number): string {
  return (cents / CENTS_PER_REAL).toLocaleString(LOCALE, { minimumFractionDigits: 2 })
}
