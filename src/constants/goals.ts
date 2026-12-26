import type { GoalKind, GoalStatus } from '../hooks/useGoals'

/** Name of each kind of goal. */
export const GOAL_KIND_LABELS: Readonly<Record<GoalKind, string>> = {
  reserva: 'Reserva',
  compra: 'Compra',
  divida: 'Dívida',
  investimento: 'Investimento',
}

/** Name of each status of a goal. */
export const GOAL_STATUS_LABELS: Readonly<Record<GoalStatus, string>> = {
  completed: 'Concluída',
  overdue: 'Atrasada',
  at_risk: 'Em risco',
  attention: 'Atenção',
  in_progress: 'Em andamento',
}

/** Limits that the services accept for a goal. */
export const GOAL_LIMITS = { name: 100 } as const

/** Texts of the goals. */
export const GOAL_TEXTS = {
  title: 'Metas',
  goals: 'Metas financeiras',
  add: 'Nova meta',
  edit: 'Editar meta',
  importTitle: 'Importar metas e envelopes',
  importNote:
    'Excel (.xlsx, .xls) ou CSV: metas precisam de nome e valor alvo; envelopes, de categoria, mês e limite. Uma meta com o mesmo nome e um envelope do mesmo mês e categoria são substituídos. O resto continua.',
  fileName: 'metas.xlsx',
  empty: 'Nenhuma meta criada.',
  totals: 'Total das metas',
  saved: 'Acumulado',
  target: 'Alvo total',
  remaining: 'Restante',
  monthly: 'Aporte mensal',
  completed: 'Concluídas',
  atRisk: 'Em risco',
  completedOf: (completed: number, count: number) => `${completed} de ${count}`,
  progress: 'Progresso',
  savedOf: (saved: string, target: string) => `${saved} de ${target}`,
  deadline: 'Prazo',
  /** Shown by a browser that has no month picker. */
  deadlineHint: 'AAAA-MM',
  noDeadline: 'Sem prazo',
  required: 'Aporte necessário',
  projected: 'Conclusão prevista',
  noProjection: 'Indefinida',
  contribute: 'Aportar',
  contributeTitle: (name: string) => `Aportar em ${name}`,
  contributions: 'Aportes',
  contributionsOf: (name: string) => `Aportes de ${name}`,
  noContributions: 'Nenhum aporte. O acumulado veio do valor digitado na meta.',
  contributionOf: (amount: string, date: string) => `Excluir o aporte de ${amount}, ${date}`,
  deleteContributionTitle: 'Excluir aporte',
  deleteContributionQuestion: (amount: string, date: string) =>
    `Excluir o aporte de ${amount}, de ${date}? O valor sai do acumulado da meta.`,
  deleteTitle: 'Excluir meta',
  deleteQuestion: (name: string) => `Excluir “${name}” e os seus aportes? Não dá para desfazer.`,
} as const
