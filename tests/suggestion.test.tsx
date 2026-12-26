import { screen, waitFor } from '@testing-library/react'
import { userEvent } from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { ENTRY_TEXTS } from '../src/constants/entries'
import { FIELD_LABELS } from '../src/constants/fields'
import { useMonthChoice } from '../src/hooks/useMonth'
import { renderApp } from './renderApp'
import { HOME } from './samples'
import { stubServer } from './server'

const CINEMA = { 'GET /categories/suggestion?description=Cinema': suggestion('lazer') }

function suggestion(category: string | null) {
  return { category, direction: category === null ? null : 'saida' }
}

async function describeEntry(description: string) {
  await userEvent.click(await screen.findByRole('button', { name: ENTRY_TEXTS.add }))
  await userEvent.type(screen.getByLabelText(FIELD_LABELS.description), description)
  await userEvent.tab()
}

beforeEach(() => useMonthChoice.setState(useMonthChoice.getInitialState()))

describe('category of a new entry', () => {
  it('is suggested by the description', async () => {
    stubServer({ ...HOME, ...CINEMA })
    renderApp('/')

    await describeEntry('Cinema')
    const category = dialogCategory()
    await waitFor(() => expect(category).toHaveValue('lazer'))
    expect(category).toHaveAccessibleDescription(ENTRY_TEXTS.suggested)

    await userEvent.selectOptions(category, 'moradia')
    expect(category).not.toHaveAccessibleDescription()
  })

  it('stays as the person chose it', async () => {
    const sent = stubServer({ ...HOME, ...CINEMA })
    renderApp('/')

    await userEvent.click(await screen.findByRole('button', { name: ENTRY_TEXTS.add }))
    await userEvent.selectOptions(dialogCategory(), 'moradia')
    await userEvent.type(screen.getByLabelText(FIELD_LABELS.description), 'Cinema')
    await userEvent.tab()

    expect(dialogCategory()).toHaveValue('moradia')
    expect(sent.some(({ path }) => path.includes('suggestion'))).toBe(false)
  })

  it.each([
    {
      name: 'nobody can tell',
      answers: { [`GET /categories/suggestion?description=Xyz`]: suggestion(null) },
    },
    { name: 'the server fails', answers: {} },
  ])('does not change when $name', async ({ answers }) => {
    const sent = stubServer({ ...HOME, ...answers })
    renderApp('/')

    await describeEntry('Xyz')
    await waitFor(() => expect(sent.at(-1)?.path).toBe('/categories/suggestion?description=Xyz'))
    expect(dialogCategory()).toHaveValue('moradia')
    expect(screen.queryByText(ENTRY_TEXTS.suggested)).not.toBeInTheDocument()
  })
})

function dialogCategory(): HTMLElement {
  const [category] = screen.getAllByLabelText(FIELD_LABELS.category).slice(-1)
  if (category === undefined) {
    throw new Error('no category')
  }
  return category
}
