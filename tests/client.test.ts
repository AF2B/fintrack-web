import { describe, expect, it } from 'vitest'

import { getJson, InvalidResponseError, sendJson } from '../src/lib/api/client'
import {
  DecodeError,
  flag,
  list,
  oneOf,
  optional,
  record,
  text,
  whole,
} from '../src/lib/api/decode'
import { problem, REQUEST_ID, stubServer } from './server'

const { signal } = new AbortController()

describe('client', () => {
  it('sends a value as JSON and reads an empty answer', async () => {
    const sent = stubServer({ 'PUT /goals/1': new Response(null, { status: 204 }) })

    await expect(sendJson('PUT', '/goals/1', { name: 'Viagem' })).resolves.toBeUndefined()
    expect(sent).toEqual([{ method: 'PUT', path: '/goals/1', body: { name: 'Viagem' } }])
  })

  it('keeps why the server refused', async () => {
    stubServer({ 'GET /a': problem(422, 'invalid_value', ['date']) })

    await expect(getJson('/a', signal)).rejects.toMatchObject({
      status: 422,
      code: 'invalid_value',
      fields: ['date'],
      requestId: REQUEST_ID,
    })
  })

  it('survives an answer that is not JSON', async () => {
    stubServer({
      'GET /page': new Response('<html>'),
      'GET /proxy': new Response('<html>', { status: 502 }),
    })

    await expect(getJson('/page', signal)).rejects.toThrow(InvalidResponseError)
    await expect(getJson('/proxy', signal)).rejects.toMatchObject({
      status: 502,
      code: 'service_unavailable',
      fields: [],
    })
  })
})

describe('decode', () => {
  const source = { name: 'Ana', count: 2, open: true, none: null }

  it('reads what is right', () => {
    expect(text(source, 'name')).toBe('Ana')
    expect(whole(source, 'count')).toBe(2)
    expect(flag(source, 'open')).toBe(true)
    expect(oneOf(source, 'name', ['Bia', 'Ana'])).toBe('Ana')
    expect(optional(source, 'none', text)).toBeUndefined()
    expect(list([source], 'list', (item) => text(record(item, 'item'), 'name'))).toEqual(['Ana'])
  })

  it.each([
    () => text(source, 'count'),
    () => whole({ count: 1.5 }, 'count'),
    () => flag(source, 'missing'),
    () => oneOf(source, 'name', ['Bia']),
    () => record([], 'item'),
    () => list({}, 'list', String),
    () => optional({ name: 1 }, 'name', text),
  ])('refuses what is wrong (%#)', (read) => {
    expect(read).toThrow(DecodeError)
  })
})
