import type { Order } from '../hooks/useOrder'
import type { Direction } from '../hooks/useTransactions'

/** Name of each direction. */
export const DIRECTION_LABELS: Readonly<Record<Direction, string>> = {
  saida: 'Saída',
  entrada: 'Entrada',
}

/** Name of each order of the list. */
export const ORDER_LABELS: Readonly<Record<Order, string>> = {
  oldest: 'Data',
  newest: 'Mais recentes',
  largest: 'Maior valor',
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
  suggested: 'Sugerida pela descrição',
  copy: 'Fazer uma cópia',
  copyNote: 'Mude o que for diferente e salve. O lançamento original continua como está.',
  deleteTitle: 'Excluir lançamento',
  deleteQuestion: (description: string, date: string, amount: string) =>
    `Excluir “${description}”, de ${date}, no valor de ${amount}?`,
  deleted: (description: string) => `“${description}” foi excluído.`,
  deletedMany: (count: number) => `${count} lançamentos excluídos.`,
  undo: 'Desfazer',
  mark: (description: string, date: string) => `Marcar ${description}, ${date}`,
  markAll: 'Marcar todos os da lista',
  marked: (count: number) => `${count} ${count === 1 ? 'marcado' : 'marcados'}`,
  unmark: 'Desmarcar',
  moveTo: 'Trocar para…',
  move: 'Trocar',
  deleteMarked: 'Excluir os marcados',
  deleteManyQuestion: (count: number) =>
    count === 1 ? 'Excluir o lançamento marcado?' : `Excluir os ${count} lançamentos marcados?`,
  empty: 'Nenhum lançamento neste mês.',
  noMatch: 'Nenhum lançamento com este filtro.',
  filter: 'Filtro dos lançamentos',
  search: 'Buscar',
  searchHint: 'Descrição ou nota',
  all: 'Todas',
  allDirections: 'Todos',
  order: 'Ordem',
  from: 'De',
  to: 'Até',
  tags: 'Etiquetas',
  tagCount: (count: number) => `${count} ${count === 1 ? 'lançamento' : 'lançamentos'}`,
  tagHint: 'Escreva #viagem para criar uma etiqueta',
  clearFilter: 'Limpar filtro',
  everyMonth: 'Procurar em todos os meses',
  found: 'Em todos os meses',
  foundNothing: 'Nenhum lançamento em nenhum mês.',
  foundCount: (listed: number, total: number) =>
    listed === total
      ? `${total} ${total === 1 ? 'lançamento' : 'lançamentos'}`
      : `Os ${listed} mais recentes de ${total}`,
  openMonth: 'Abrir mês',
  openMonthOf: (description: string, date: string) => `Abrir o mês de ${description}, ${date}`,
  actions: 'Ações',
  count: (shown: number, total: number) =>
    shown === total ? `${total} no mês` : `${shown} de ${total} no mês`,
  installment: (number: number, count: number) => `${number}/${count}`,
} as const
