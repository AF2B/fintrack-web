import { fireEvent, screen, waitFor, within } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { FILE_TEXTS } from '../src/constants/files'
import { FIELD_LABELS, FORM_TEXTS } from '../src/constants/fields'
import { PATHS } from '../src/constants/paths'
import { ERROR_TEXTS, REMOTE_TEXTS } from '../src/constants/remote'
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
    // The button that opened the question left with its line.
    await waitFor(() =>
      expect(screen.getByRole('region', { name: SETTINGS_TEXTS.categories })).toHaveFocus(),
    )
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
    const created = sent.find(({ method }) => method === 'POST')
    expect(created?.body).toEqual({ label: 'Lazer', icon: '' })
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

describe('backup', () => {
  const OLD_BACKUP = new File(['{:format 1}'], 'fintrack.edn')

  it('asks for a file again when it changed after it was chosen', async () => {
    const changed = new File(['{:format 1}'], 'fintrack.edn')
    // What a browser does: it refuses to read a file that is not the chosen one anymore.
    vi.spyOn(changed, 'slice').mockImplementation(() => {
      const part = new Blob()
      part.arrayBuffer = () => Promise.reject(new DOMException('changed', 'NotReadableError'))
      return part
    })
    const sent = stubServer({})
    renderApp(PATHS.settings)

    await userEvent.click(await screen.findByRole('button', { name: SETTINGS_TEXTS.restore }))
    const field = screen.getByLabelText(FILE_TEXTS.file)
    await userEvent.upload(field, changed)
    await userEvent.click(screen.getByRole('button', { name: SETTINGS_TEXTS.restoreConfirm }))

    const alert = await within(screen.getByRole('dialog')).findByRole('alert')
    expect(alert).toHaveTextContent(REMOTE_TEXTS.changedFile)
    expect(sent.filter(({ method }) => method !== 'GET')).toEqual([])
  })

  it('forgets the file when a person goes to choose again', async () => {
    stubServer({})
    renderApp(PATHS.settings)

    await userEvent.click(await screen.findByRole('button', { name: SETTINGS_TEXTS.restore }))
    const field = screen.getByLabelText<HTMLInputElement>(FILE_TEXTS.file)
    await userEvent.upload(field, OLD_BACKUP)
    await userEvent.click(field)

    // The browser reports nothing when the same file is chosen twice in a row.
    expect(field.files).toHaveLength(0)
    expect(screen.getByRole('button', { name: SETTINGS_TEXTS.restoreConfirm })).toBeDisabled()
  })

  it('replaces everything, and tells what was left out', async () => {
    const sent = stubServer({
      'GET /categories': CATEGORIES,
      'PUT /backup': { skipped_drafts: 2 },
    })
    renderApp(PATHS.settings)

    await userEvent.click(await screen.findByRole('button', { name: SETTINGS_TEXTS.restore }))
    await userEvent.upload(screen.getByLabelText(FILE_TEXTS.file), OLD_BACKUP)
    await userEvent.click(screen.getByRole('button', { name: SETTINGS_TEXTS.restoreConfirm }))

    expect(await screen.findByText(SETTINGS_TEXTS.restored(2))).toBeVisible()
    expect(sent.find(({ method }) => method === 'PUT')?.body).toBe(OLD_BACKUP)
  })

  it('stays open when a person gives up on choosing a file', async () => {
    stubServer({ 'GET /categories': CATEGORIES })
    renderApp(PATHS.settings)

    await userEvent.click(await screen.findByRole('button', { name: SETTINGS_TEXTS.restore }))
    const dialog = screen.getByRole('dialog')
    // The browser tells the file field, and the event goes up to the dialog.
    fireEvent(screen.getByLabelText(FILE_TEXTS.file), new Event('cancel', { bubbles: true }))
    expect(dialog).toBeInTheDocument()

    fireEvent(dialog, new Event('cancel', { cancelable: true }))
    expect(dialog).not.toBeInTheDocument()
  })

  it('refuses a file that is not a backup', async () => {
    stubServer({
      'GET /categories': CATEGORIES,
      'PUT /backup': problem(422, 'unreadable_backup'),
    })
    renderApp(PATHS.settings)

    await userEvent.click(await screen.findByRole('button', { name: SETTINGS_TEXTS.restore }))
    await userEvent.upload(screen.getByLabelText(FILE_TEXTS.file), OLD_BACKUP)
    await userEvent.click(screen.getByRole('button', { name: SETTINGS_TEXTS.restoreConfirm }))

    expect(await screen.findByRole('alert')).toHaveTextContent(
      ERROR_TEXTS['unreadable_backup'] ?? '',
    )
  })
})
