/** Limits that the ledger accepts for a category. */
export const CATEGORY_LIMITS = { label: 40, icon: 16 } as const

/** Texts of the settings. */
export const SETTINGS_TEXTS = {
  title: 'Ajustes',
  categories: 'Categorias',
  addCategory: 'Nova categoria',
  iconHint: '🏷️',
  origin: 'Origem',
  builtIn: 'Do sistema',
  custom: 'Sua',
  remove: 'Remover',
  removeCategoryTitle: 'Remover categoria',
  removeCategoryQuestion: (label: string) =>
    `Remover “${label}”? Os lançamentos antigos continuam com ela.`,
} as const
