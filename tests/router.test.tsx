import { screen } from '@testing-library/react'
import { expect, it } from 'vitest'

import { FALLBACK_TEXTS } from '../src/constants/fallback'
import { renderApp } from './renderApp'
import { stubServer } from './server'

it('explains an address that does not exist', async () => {
  stubServer({})
  renderApp('/nope')

  expect(await screen.findByRole('heading', { name: FALLBACK_TEXTS.notFoundTitle })).toBeVisible()
  expect(screen.getByRole('link', { name: FALLBACK_TEXTS.backHome })).toHaveAttribute('href', '/')
})
