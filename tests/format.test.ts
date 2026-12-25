import { describe, expect, it } from 'vitest'

import {
  formatCents,
  formatDate,
  formatMonth,
  formatShare,
  monthOf,
  parseCents,
  toAmountText,
} from '../src/lib/format'

const NO_BREAK_SPACE = '\u00A0'

describe('format', () => {
  it('writes values as a person reads them', () => {
    expect(formatCents(123_456).replace(NO_BREAK_SPACE, ' ')).toBe('R$ 1.234,56')
    expect(formatCents(-5).replace(NO_BREAK_SPACE, ' ')).toBe('-R$ 0,05')
    expect(formatShare(1234)).toBe('12,3%')
    // A date without a time is in UTC: it must not move to the day before.
    expect(formatDate('2026-04-01')).toBe('01/04/2026')
    expect(formatMonth('2026-04')).toBe('abril de 2026')
    expect(monthOf('2026-04-15')).toBe('2026-04')
  })
})

describe('parseCents', () => {
  it.each([
    ['1234,56', 123_456],
    ['1.234,56', 123_456],
    ['R$ 10', 1000],
    ['0,5', 50],
    ['1.000.000', 100_000_000],
  ])('reads %s', (text, cents) => {
    expect(parseCents(text)).toBe(cents)
  })

  it.each(['', 'abc', '1,234', '12.34', '-5', '1e3', '9'.repeat(20)])('refuses %j', (text) => {
    expect(parseCents(text)).toBeUndefined()
  })

  it('reads back every amount it writes', () => {
    for (const cents of [1, 10, 99, 100, 101, 99_999, 100_000, 123_456_789, 999_999_999_999]) {
      expect(parseCents(toAmountText(cents))).toBe(cents)
    }
  })
})
