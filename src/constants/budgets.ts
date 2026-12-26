import type { BudgetStatus } from '../hooks/useBudgets'

/** Name of each status of a budget. */
export const BUDGET_STATUS_LABELS: Readonly<Record<BudgetStatus, string>> = {
  none: 'Sem limite',
  ok: 'Dentro do limite',
  warning: 'Perto do limite',
  over: 'Acima do limite',
}

/** Texts of the budgets. */
export const BUDGET_TEXTS = {
  title: 'Envelopes do mês',
  totals: 'Total dos envelopes',
  totalLimit: 'Limite total',
  unplanned: 'Fora dos envelopes',
  limit: 'Limite',
  spent: 'Gasto',
  available: 'Disponível',
  used: 'Usado',
  noLimit: '—',
  copy: 'Copiar limites anteriores',
  set: 'Definir',
  setTitle: (category: string) => `Limite de ${category}`,
  removeNote: 'Deixe vazio para tirar o limite.',
  usual: (average: string, months: number) =>
    months === 1
      ? `No mês anterior com gastos, foram ${average}.`
      : `Você costuma gastar ${average} por mês (média de ${months} meses).`,
  pressure: 'Orçamentos sob pressão',
  usage: (spent: string, limit: string, share: string) => `${spent} de ${limit} · ${share}`,
} as const
