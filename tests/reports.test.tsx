import { screen, waitFor } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { FILE_TEXTS } from '../src/constants/files'
import { PATHS } from '../src/constants/paths'
import { useMonthChoice } from '../src/hooks/useMonth'
import { watchSavedFiles } from './files'
import { renderApp } from './renderApp'
import { CATEGORIES, HISTORY, HOME } from './samples'
import { stubServer } from './server'

const PDF = new Response('%PDF')

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))

describe('report', () => {
  it.each([
    {
      page: PATHS.home,
      name: 'fintrack-2026-04.pdf',
      server: { ...HOME, 'GET /reports/months/2026-04': PDF },
    },
    {
      page: PATHS.history,
      name: 'fintrack-historico.pdf',
      server: {
        'GET /archives': HISTORY,
        'GET /categories': CATEGORIES,
        'GET /reports/history': PDF,
      },
    },
  ])('is saved from $page', async ({ page, name, server }) => {
    stubServer(server)
    const names = watchSavedFiles()
    renderApp(page)

    await userEvent.click(await screen.findByRole('button', { name: FILE_TEXTS.report }))
    await waitFor(() => expect(names).toEqual([name]))
  })
})
