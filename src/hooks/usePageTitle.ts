import { useRouterState } from '@tanstack/react-router'
import { useEffect } from 'react'

import { FALLBACK_TEXTS } from '../constants/fallback'
import { MENU, tabTitle } from '../constants/layout'

/** Names the tab of the browser after the page, which screen readers also announce. */
export function usePageTitle(): void {
  const address = useRouterState({ select: ({ location }) => location.pathname })
  const page = MENU.find(({ path }) => path === address)
  const title = tabTitle(page?.label ?? FALLBACK_TEXTS.notFoundTitle)

  useEffect(() => {
    document.title = title
  }, [title])
}
