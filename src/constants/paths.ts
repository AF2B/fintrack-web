/** Every address of the site. */
export const PATHS = {
  home: '/',
  commitments: '/compromissos',
  charts: '/graficos',
  goals: '/metas',
  settings: '/ajustes',
} as const

/** Address of a page. */
export type Path = (typeof PATHS)[keyof typeof PATHS]
