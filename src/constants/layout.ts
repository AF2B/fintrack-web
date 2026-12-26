import { PATHS, type Path } from './paths'

/** Texts of the frame around every page. */
export const LAYOUT_TEXTS = {
  navigation: 'Páginas',
  signOut: 'Sair',
  family: 'Conta da família',
} as const

/** Name of a tab of the browser, with what tells the tabs apart first. */
export const tabTitle = (page: string) => `${page} · FinTrack`

/** Address that ends the session, answered by the login proxy. */
export const SIGN_OUT_ADDRESS = '/oauth2/sign_out'

/** Pages of the menu, in order. */
export const MENU: readonly { readonly path: Path; readonly label: string }[] = [
  { path: PATHS.home, label: 'Planilha' },
  { path: PATHS.commitments, label: 'Compromissos' },
  { path: PATHS.simulation, label: 'E se?' },
  { path: PATHS.accounts, label: 'Contas' },
  { path: PATHS.charts, label: 'Gráficos' },
  { path: PATHS.prices, label: 'Preços' },
  { path: PATHS.goals, label: 'Metas' },
  { path: PATHS.history, label: 'Histórico' },
  { path: PATHS.settings, label: 'Ajustes' },
]
