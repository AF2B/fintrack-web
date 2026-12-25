import { PATHS, type Path } from './paths'

/** Texts of the frame around every page. */
export const LAYOUT_TEXTS = {
  navigation: 'Páginas',
  signOut: 'Sair',
} as const

/** Address that ends the session, answered by the login proxy. */
export const SIGN_OUT_ADDRESS = '/oauth2/sign_out'

/** Pages of the menu, in order. */
export const MENU: readonly { readonly path: Path; readonly label: string }[] = [
  { path: PATHS.home, label: 'Planilha' },
  { path: PATHS.commitments, label: 'Compromissos' },
  { path: PATHS.charts, label: 'Gráficos' },
  { path: PATHS.goals, label: 'Metas' },
  { path: PATHS.history, label: 'Histórico' },
  { path: PATHS.settings, label: 'Ajustes' },
]
