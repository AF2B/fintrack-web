import type { Category } from '../../hooks/useCategories'

/** Writes a category with its icon. One that is not listed keeps its code. */
export function categoryLabel(categories: readonly Category[], id: string): string {
  const category = categories.find((candidate) => candidate.id === id)
  return category === undefined ? id : `${category.icon} ${category.label}`
}

/** Categories that a new item can use, plus the one it already has. */
export function selectableCategories(
  categories: readonly Category[],
  current?: string,
): readonly Category[] {
  return categories.filter((category) => !category.removed || category.id === current)
}

/** Tells whether a category is only for money that comes in. */
export function isOnlyIncome(categories: readonly Category[], id: string | undefined): boolean {
  return categories.some((category) => category.id === id && category.income)
}
