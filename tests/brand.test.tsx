import { screen, within } from '@testing-library/react'
import { expect, it } from 'vitest'

import { renderApp } from './renderApp'
import { stubServer } from './server'

// Written out on purpose: the wordmark never follows the name of the project.
const WORDMARK = 'BORBA.'

it('keeps the wordmark in the header, linking to the home page', async () => {
  stubServer({})
  renderApp('/nope')

  const header = await screen.findByRole('banner')
  expect(within(header).getByRole('link', { name: WORDMARK })).toHaveAttribute('href', '/')
})
