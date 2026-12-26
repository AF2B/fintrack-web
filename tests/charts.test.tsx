import { fireEvent, screen, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { CHART_TEXTS } from '../src/constants/charts'
import { HOME_TEXTS } from '../src/constants/home'
import { PATHS } from '../src/constants/paths'
import { useMonthChoice } from '../src/hooks/useMonth'
import { nearestIndex, toPercent } from '../src/lib/scale'
import { renderApp } from './renderApp'
import { HOME, SHEET } from './samples'
import { stubServer } from './server'

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))

describe('charts', () => {
  it('tells the same numbers in the charts and in the table', async () => {
    stubServer(HOME)
    renderApp(PATHS.charts)

    const balance = within(await screen.findByRole('region', { name: CHART_TEXTS.balance }))
    expect(balance.getByRole('img', { name: HOME_TEXTS.balance })).toBeVisible()
    const [, first, last] = balance.getAllByRole('row', { hidden: true })
    expect(first).toHaveTextContent(/05\/04\/2026R\$\s5\.000,00/)
    expect(last).toHaveTextContent(/06\/04\/2026R\$\s3\.500,00/)
    expect(screen.getByRole('region', { name: CHART_TEXTS.spending })).toHaveTextContent('100%')
    expect(screen.getByRole('region', { name: CHART_TEXTS.flow })).toHaveTextContent(
      /EntradasR\$\s5\.000,00SaídasR\$\s1\.500,00/,
    )
  })

  it('shows the value under the pointer', async () => {
    stubServer(HOME)
    renderApp(PATHS.charts)

    const chart = await screen.findByRole('img', { name: HOME_TEXTS.balance })
    expect(screen.queryByText(/3\.500,00/, { selector: 'strong' })).not.toBeInTheDocument()
    fireEvent.pointerMove(chart, { clientX: 0 })
    expect(screen.getByText(/R\$/, { selector: 'strong' })).toBeVisible()
    fireEvent.pointerLeave(chart.parentElement ?? chart)
    expect(screen.queryByText(/R\$/, { selector: 'strong' })).not.toBeInTheDocument()
  })

  it.each([
    { lowest: -10_000, isZeroShown: false },
    { lowest: -200_000, isZeroShown: true },
  ])('writes zero beside the chart only away from $lowest', async ({ lowest, isZeroShown }) => {
    const balance = [
      { date: '2026-04-05', balance_cents: lowest },
      { date: '2026-04-06', balance_cents: 800_000 },
    ]
    stubServer({ ...HOME, 'GET /transactions?month=2026-04': { ...SHEET, balance } })
    renderApp(PATHS.charts)

    const panel = within(await screen.findByRole('region', { name: CHART_TEXTS.balance }))
    expect(panel.queryAllByText(/^R\$\s0,00$/)).toHaveLength(isZeroShown ? 1 : 0)
    expect(panel.getAllByText(/8\.000,00/, { selector: 'span' })).toHaveLength(1)
  })

  it('has nothing to draw in an empty month', async () => {
    stubServer(HOME)
    renderApp(PATHS.charts)

    await userEvent.selectOptions(await screen.findByLabelText(HOME_TEXTS.month), '2026-03')
    expect(await screen.findByText(CHART_TEXTS.empty)).toBeVisible()
  })
})

describe('scale', () => {
  it('places values, and a single one in the middle', () => {
    expect(toPercent(5, 0, 10)).toBe(50)
    expect(toPercent(0, 10, 0)).toBe(100)
    expect(toPercent(7, 7, 7)).toBe(50)
  })

  it('finds the closest position', () => {
    expect(nearestIndex([0, 40, 100], 65)).toBe(1)
    expect(nearestIndex([0, 40, 100], 90)).toBe(2)
  })
})
