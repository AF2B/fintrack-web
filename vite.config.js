import { createHash } from 'node:crypto'
import { readFileSync } from 'node:fs'
import { defineConfig } from 'vite'

const LOCAL_BACKEND = 'http://127.0.0.1:8080'

/** Fonts keep their names: the page of the login asks for them before the site opens. */
const FONT_ADDRESS = 'fonts/[name][extname]'
const FILE_ADDRESS = 'assets/[name]-[hash][extname]'

const WORKER_SOURCE = new URL('./src/worker.js', import.meta.url)
const PAGE_FILE = 'index.html'

/** Writes the service worker, with the list of every file that the site needs to open. */
const worker = () => ({
  name: 'worker',
  apply: 'build',
  enforce: 'post',
  generateBundle(_options, bundle) {
    const hash = createHash('sha256')
    for (const file of Object.values(bundle)) {
      hash.update(file.type === 'chunk' ? file.code : file.source)
    }
    const files = Object.keys(bundle).filter((name) => name !== PAGE_FILE)
    const site = { version: hash.digest('hex'), files: files.map((name) => `/${name}`) }
    this.emitFile({
      type: 'asset',
      fileName: 'sw.js',
      source: `const SITE = ${JSON.stringify(site)}\n\n${readFileSync(WORKER_SOURCE, 'utf8')}`,
    })
  },
})

export default defineConfig({
  plugins: [worker()],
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
