import { main } from '../output/Main/index.js'
import './styles/site.css'

main()

// The browser only accepts it in a safe address. Without it the site works the same, with a
// network.
if (import.meta.env.PROD && 'serviceWorker' in navigator) {
  navigator.serviceWorker.register('/sw.js').catch(() => undefined)
}
