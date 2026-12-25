import react from '@vitejs/plugin-react'
import { defineConfig } from 'vitest/config'

const LOCAL_BACKEND = 'http://127.0.0.1:8080'

/** Longer than any single wait inside a test, which then says what was missing. */
const TEST_TIMEOUT_MS = 20_000

/** Fonts keep their names: the page of the login asks for them before the site opens. */
const FONT_ADDRESS = 'fonts/[name][extname]'
const FILE_ADDRESS = 'assets/[name]-[hash][extname]'

export default defineConfig({
  plugins: [react()],
  build: {
    rolldownOptions: {
      output: {
        assetFileNames: ({ names }) =>
          names.some((name) => name.endsWith('.ttf')) ? FONT_ADDRESS : FILE_ADDRESS,
      },
    },
  },
  server: {
    // Same origin as in production, where the proxy also removes the prefix.
    proxy: {
      '/api': {
        target: LOCAL_BACKEND,
        rewrite: (path) => path.replace(/^\/api/, ''),
      },
    },
  },
  test: {
    environment: 'jsdom',
    include: ['tests/**/*.test.{ts,tsx}'],
    setupFiles: ['tests/setup.ts'],
    restoreMocks: true,
    testTimeout: TEST_TIMEOUT_MS,
    unstubGlobals: true,
  },
})
