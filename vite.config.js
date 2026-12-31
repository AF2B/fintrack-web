import { defineConfig } from 'vite'

const LOCAL_BACKEND = 'http://127.0.0.1:8080'

/** Fonts keep their names: the page of the login asks for them before the site opens. */
const FONT_ADDRESS = 'fonts/[name][extname]'
const FILE_ADDRESS = 'assets/[name]-[hash][extname]'

export default defineConfig({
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
})
