/** Every address of the site. */
export const PATHS = {
  home: '/',
  commitments: '/compromissos',
  accounts: '/contas',
  simulation: '/e-se',
  charts: '/graficos',
  prices: '/precos',
  goals: '/metas',
  history: '/historico',
  settings: '/ajustes',
} as const

/** Address of a page. */
export type Path = (typeof PATHS)[keyof typeof PATHS]
