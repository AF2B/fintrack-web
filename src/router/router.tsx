import {
  createRootRoute,
  createRoute,
  createRouter,
  lazyRouteComponent,
  type RouterHistory,
} from '@tanstack/react-router'

import { PATHS } from '../constants/paths'
import { Layout } from '../pages/layout/Layout'
import { NotFoundPage } from '../pages/not-found/NotFoundPage'
import { UnexpectedErrorPage } from '../pages/unexpected-error/UnexpectedErrorPage'

const rootRoute = createRootRoute({ component: Layout })

const homeRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: PATHS.home,
  component: lazyRouteComponent(() => import('../pages/home/HomePage'), 'HomePage'),
})

const commitmentsRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: PATHS.commitments,
  component: lazyRouteComponent(
    () => import('../pages/commitments/CommitmentsPage'),
    'CommitmentsPage',
  ),
})

const simulationRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: PATHS.simulation,
  component: lazyRouteComponent(
    () => import('../pages/simulation/SimulationPage'),
    'SimulationPage',
  ),
})

const accountsRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: PATHS.accounts,
  component: lazyRouteComponent(() => import('../pages/accounts/AccountsPage'), 'AccountsPage'),
})

const chartsRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: PATHS.charts,
  component: lazyRouteComponent(() => import('../pages/charts/ChartsPage'), 'ChartsPage'),
})

const pricesRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: PATHS.prices,
  component: lazyRouteComponent(() => import('../pages/prices/PricesPage'), 'PricesPage'),
})

const goalsRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: PATHS.goals,
  component: lazyRouteComponent(() => import('../pages/goals/GoalsPage'), 'GoalsPage'),
})

const historyRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: PATHS.history,
  component: lazyRouteComponent(() => import('../pages/history/HistoryPage'), 'HistoryPage'),
})

const settingsRoute = createRoute({
  getParentRoute: () => rootRoute,
  path: PATHS.settings,
  component: lazyRouteComponent(() => import('../pages/settings/SettingsPage'), 'SettingsPage'),
})

const routeTree = rootRoute.addChildren([
  homeRoute,
  commitmentsRoute,
  simulationRoute,
  accountsRoute,
  chartsRoute,
  pricesRoute,
  goalsRoute,
  historyRoute,
  settingsRoute,
])

/**
 * Builds the router with every route of the site.
 *
 * @param history - browser history in the site, memory history in the tests
 */
export function createAppRouter(history: RouterHistory) {
  return createRouter({
    routeTree,
    history,
    defaultNotFoundComponent: NotFoundPage,
    defaultErrorComponent: UnexpectedErrorPage,
  })
}

declare module '@tanstack/react-router' {
  interface Register {
    router: ReturnType<typeof createAppRouter>
  }
}
