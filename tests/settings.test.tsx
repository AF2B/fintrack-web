import { screen, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { describe, expect, it } from 'vitest'

import { FIELD_LABELS, FORM_TEXTS } from '../src/constants/fields'
import { PATHS } from '../src/constants/paths'
import { ERROR_TEXTS } from '../src/constants/remote'
import { SETTINGS_TEXTS } from '../src/constants/settings'
import { renderApp } from './renderApp'
import { CATEGORIES } from './samples'
import { problem, stubServer } from './server'

const PET = { id: 'custom-2', label: 'Pet', icon: '🐾', removed: false }

describe('categories', () => {
  it('lists what new entries can use, and removes only the custom ones', async () => {
    let list = [...CATEGORIES, PET]
    stubServer({
      'GET /categories': () => list,
      'DELETE /categories/custom-2': () => {
        list = CATEGORIES
        return new Response(null, { status: 204 })
      },
    })
    renderApp(PATHS.settings)

    expect(await screen.findByRole('row', { name: /Moradia/ })).toBeVisible()
    expect(screen.queryByRole('row', { name: /Antiga/ })).not.toBeInTheDocument()
    expect(screen.queryByRole('button', { name: 'Remover Moradia' })).not.toBeInTheDocument()

    await userEvent.click(screen.getByRole('button', { name: 'Remover Pet' }))
    const dialog = screen.getByRole('dialog', { name: SETTINGS_TEXTS.removeCategoryTitle })
    await userEvent.click(within(dialog).getByRole('button', { name: SETTINGS_TEXTS.remove }))
    expect(await screen.findByRole('row', { name: /Moradia/ })).toBeVisible()
    expect(screen.queryByRole('row', { name: /Pet/ })).not.toBeInTheDocument()
  })

  it('keeps the dialog open when the name is taken', async () => {
    const sent = stubServer({
      'GET /categories': CATEGORIES,
      'POST /categories': problem(409, 'duplicate'),
    })
    renderApp(PATHS.settings)

    await userEvent.click(await screen.findByRole('button', { name: SETTINGS_TEXTS.addCategory }))
    await userEvent.type(screen.getByLabelText(FIELD_LABELS.label), 'Lazer')
    await userEvent.click(screen.getByRole('button', { name: FORM_TEXTS.save }))

    expect(await screen.findByRole('alert')).toHaveTextContent(ERROR_TEXTS['duplicate'] ?? '')
    expect(sent.at(-1)?.body).toEqual({ label: 'Lazer', icon: '' })
  })
})

describe('data', () => {
  it('clears the open months only after a confirmation', async () => {
    const sent = stubServer({
      'GET /categories': CATEGORIES,
      'DELETE /transactions': new Response(null, { status: 204 }),
    })
    renderApp(PATHS.settings)

    await userEvent.click(await screen.findByRole('button', { name: SETTINGS_TEXTS.clear }))
    expect(sent.some(({ method }) => method === 'DELETE')).toBe(false)

    await userEvent.click(screen.getByRole('button', { name: SETTINGS_TEXTS.clearConfirm }))
    expect(sent).toContainEqual({ method: 'DELETE', path: '/transactions', body: undefined })
  })
})
