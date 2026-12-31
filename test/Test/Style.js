import { readdirSync, readFileSync } from 'node:fs'

const SOURCES = new URL('../../src/', import.meta.url)

const filesOf = (extension) =>
  readdirSync(SOURCES, { recursive: true })
    .filter((name) => name.endsWith(extension))
    .map((name) => readFileSync(new URL(name, SOURCES), 'utf8'))
    .join('\n')

const found = (text, pattern) =>
  [...new Set([...text.matchAll(pattern)].map(([, name]) => name))].toSorted()

const code = filesOf('.purs')
const styles = filesOf('.css')
  .replaceAll(/\/\*[^]*?\*\//g, '')
  .replaceAll(/@import[^;]*;/g, '')

/** Every class that a style sheet has. */
export const styled = found(styles, /\.([a-z][a-z0-9-]*)/g)

/** Every class that a page asks for by itself. */
export const asked = found(code, /\bcss "([a-z0-9-]+)"/g)

/** Every text of the code that could be a class. */
export const mentioned = found(code, /"([a-z][a-z0-9 -]*)"/g).flatMap((text) => text.split(' '))
