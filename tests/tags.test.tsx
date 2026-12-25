import { screen, waitFor } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { useMonthChoice } from '../src/hooks/useMonth'
import { renderApp } from './renderApp'
import { HOME, RENT, SHEET } from './samples'
import { stubServer } from './server'

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))

describe('tags of a month', () => {
  it('list only the entries of the chosen one, and all when it is let go', async () => {
    stubServer({
      ...HOME,
      'GET /transactions?month=2026-04&tag=f%C3%A9rias': { ...SHEET, transactions: [RENT] },
    })
    renderApp('/')

    const tag = await screen.findByRole('button', {
      name: /#férias\s*1 lançamento · − R\$\s1\.500,00/,
    })
    expect(tag).toHaveAttribute('aria-pressed', 'false')
    await userEvent.click(tag)
    await waitFor(() => expect(screen.queryByText('Salário')).not.toBeInTheDocument())
    expect(screen.getByText('Aluguel')).toBeVisible()

    const chosen = screen.getByRole('button', { name: /#férias/ })
    expect(chosen).toHaveAttribute('aria-pressed', 'true')
    await userEvent.click(chosen)
    expect(await screen.findByText('Salário')).toBeVisible()
  })
})
