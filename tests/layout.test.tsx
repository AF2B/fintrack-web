import { screen, waitFor, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { describe, expect, it } from 'vitest'

import { FALLBACK_TEXTS } from '../src/constants/fallback'
import { HOME_TEXTS } from '../src/constants/home'
import { SETTINGS_TEXTS } from '../src/constants/settings'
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

  it.each([
    ...MENU.map(({ path, label }) => ({ address: path as string, title: label })),
    { address: '/nope', title: FALLBACK_TEXTS.notFoundTitle },
  ])('names the tab of $address', async ({ address, title }) => {
    stubServer({})
    renderApp(address)

    await waitFor(() => expect(document.title).toBe(`${title} · FinTrack`))
  })

  it('names the tab again when the page changes', async () => {
    stubServer({})
    renderApp('/')

    await userEvent.click(await screen.findByRole('link', { name: 'Metas' }))

    await waitFor(() => expect(document.title).toBe('Metas · FinTrack'))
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

  it('tells when a family shares the data, and warns before erasing them', async () => {
    stubServer({ 'GET /session': { email: 'ana@example.com', shared: true } })
    renderApp('/ajustes')

    expect(await screen.findByText(LAYOUT_TEXTS.family)).toBeVisible()
    expect(await screen.findByText(SETTINGS_TEXTS.familyNote)).toBeVisible()
  })

  it('hides the person where there is no login', async () => {
    stubServer(HOME)
    renderApp('/')

    expect(await screen.findByRole('heading', { name: HOME_TEXTS.title })).toBeVisible()
    expect(screen.queryByRole('link', { name: LAYOUT_TEXTS.signOut })).not.toBeInTheDocument()
  })
})
