import { screen, within } from '@testing-library/react'
import { describe, expect, it } from 'vitest'

import { HOME_TEXTS } from '../src/constants/home'
import { LAYOUT_TEXTS, MENU, SIGN_OUT_ADDRESS } from '../src/constants/layout'
import { renderApp } from './renderApp'
import { HOME } from './samples'
import { stubServer } from './server'

describe('frame', () => {
  it('marks the current page in the menu', async () => {
    stubServer({})
    renderApp('/')

    const menu = await screen.findByRole('navigation', { name: LAYOUT_TEXTS.navigation })
    expect(within(menu).getAllByRole('link')).toHaveLength(MENU.length)
    expect(within(menu).getByRole('link', { current: 'page' })).toHaveTextContent(HOME_TEXTS.title)
  })

  it('shows who is signed in and how to leave', async () => {
    stubServer({ 'GET /session': { email: 'ana@example.com' } })
    renderApp('/')

    expect(await screen.findByText('ana@example.com')).toBeVisible()
    expect(screen.getByRole('link', { name: LAYOUT_TEXTS.signOut })).toHaveAttribute(
      'href',
      SIGN_OUT_ADDRESS,
    )
  })

  it('hides the person where there is no login', async () => {
    stubServer(HOME)
    renderApp('/')

    expect(await screen.findByRole('heading', { name: HOME_TEXTS.title })).toBeVisible()
    expect(screen.queryByRole('link', { name: LAYOUT_TEXTS.signOut })).not.toBeInTheDocument()
  })
})
