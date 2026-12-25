import { QueryClientProvider } from '@tanstack/react-query'
import { createBrowserHistory, RouterProvider } from '@tanstack/react-router'
import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'

import './global.css'
import { createQueryClient } from './lib/api/queryClient'
import { createAppRouter } from './router/router'

const ROOT_ID = 'root'

const container = document.getElementById(ROOT_ID)
if (container === null) {
  throw new Error(`index.html has no #${ROOT_ID}`)
}

createRoot(container).render(
  <StrictMode>
    <QueryClientProvider client={createQueryClient()}>
      <RouterProvider router={createAppRouter(createBrowserHistory())} />
    </QueryClientProvider>
  </StrictMode>,
)
