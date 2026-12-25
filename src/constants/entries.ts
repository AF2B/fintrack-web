import type { Direction } from '../hooks/useTransactions'

/** Name of each direction. */
export const DIRECTION_LABELS: Readonly<Record<Direction, string>> = {
  saida: 'Saída',
  entrada: 'Entrada',
}

/** Sign that comes before an amount: the color never tells income from expense. */
export const DIRECTION_SIGNS: Readonly<Record<Direction, string>> = { saida: '−', entrada: '+' }

/** Limits that the ledger accepts. */
export const ENTRY_LIMITS = { description: 200, note: 1000 } as const

/** Texts of the entries. */
export const ENTRY_TEXTS = {
  title: 'Lançamentos',
  add: 'Novo lançamento',
  edit: 'Editar lançamento',
  deleteTitle: 'Excluir lançamento',
  deleteQuestion: (description: string) => `Excluir “${description}”?`,
  deleted: (description: string) => `“${description}” foi excluído.`,
  undo: 'Desfazer',
  empty: 'Nenhum lançamento neste mês.',
  noMatch: 'Nenhum lançamento com este filtro.',
  filter: 'Filtro dos lançamentos',
  search: 'Buscar',
  searchHint: 'Descrição',
  all: 'Todas',
  allDirections: 'Todos',
  from: 'De',
  to: 'Até',
  clearFilter: 'Limpar filtro',
  actions: 'Ações',
  count: (shown: number, total: number) =>
    shown === total ? `${total} no mês` : `${shown} de ${total} no mês`,
  installment: (number: number, count: number) => `${number}/${count}`,
} as const
