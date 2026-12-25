import '@testing-library/jest-dom/vitest'
import { cleanup } from '@testing-library/react'
import { afterEach } from 'vitest'

// jsdom has no scrolling, and the router scrolls to the top on navigation.
window.scrollTo = () => undefined

afterEach(cleanup)
