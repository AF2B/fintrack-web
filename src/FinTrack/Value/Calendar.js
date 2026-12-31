const LOCALE = 'pt-BR'
const MONTH_LENGTH = '2026-04'.length

// A day without a time is read as UTC, so it is written as UTC too.
const day = new Intl.DateTimeFormat(LOCALE, { timeZone: 'UTC' })
const month = new Intl.DateTimeFormat(LOCALE, { month: 'long', year: 'numeric', timeZone: 'UTC' })
const shortMonth = new Intl.DateTimeFormat(LOCALE, {
  month: 'short',
  year: '2-digit',
  timeZone: 'UTC',
})

// JavaScript takes the 31st of April as the 1st of May.
export const existsImpl = (text) => {
  const date = new Date(text)
  return !Number.isNaN(date.getTime()) && date.toISOString().startsWith(text)
}

export const addMonthsImpl = (count) => (text) => {
  const date = new Date(text)
  date.setUTCMonth(date.getUTCMonth() + count)
  return date.toISOString().slice(0, MONTH_LENGTH)
}

export const positionImpl = (text) => Date.parse(text)

export const todayImpl = () => {
  const now = new Date()
  return [
    now.getFullYear(),
    String(now.getMonth() + 1).padStart(2, '0'),
    String(now.getDate()).padStart(2, '0'),
  ].join('-')
}

export const formatDayImpl = (text) => day.format(new Date(text))

export const formatMonthImpl = (text) => month.format(new Date(text))

export const formatShortMonthImpl = (text) => shortMonth.format(new Date(text))
