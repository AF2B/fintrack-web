const LOCALE = 'pt-BR'
const MONTH_LENGTH = '2026-04'.length
const DAY_LENGTH = '2026-04-30'.length

// A day without a time is read as UTC, so it is written as UTC too.
const day = new Intl.DateTimeFormat(LOCALE, { timeZone: 'UTC' })
// An instant has the time of whoever reads it.
const moment = new Intl.DateTimeFormat(LOCALE, { dateStyle: 'short', timeStyle: 'short' })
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

export const isMomentImpl = (text) => !Number.isNaN(Date.parse(text))

export const addDaysImpl = (count) => (text) => {
  const date = new Date(text)
  date.setUTCDate(date.getUTCDate() + count)
  return date.toISOString().slice(0, DAY_LENGTH)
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

export const formatMomentImpl = (text) => moment.format(new Date(text))

export const formatMonthImpl = (text) => month.format(new Date(text))

export const formatShortMonthImpl = (text) => shortMonth.format(new Date(text))
