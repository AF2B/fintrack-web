import type { ChangeKind, ChangeProblem } from '../hooks/useSimulation'

/** How many months a person can look at. */
export const SIMULATED_MONTHS = [6, 12, 24] as const

/** Button that adds each kind of change. */
export const CHANGE_LABELS: Readonly<Record<ChangeKind, string>> = {
  purchase: 'Comprar algo',
  monthly: 'Novo ganho ou gasto',
  recurring: 'Mudar um recorrente',
  settlement: 'Quitar parcelamento',
}

/** Limits of a scenario: length of a name, and changes of one kind. */
export const CHANGE_LIMITS = { label: 100, ofKind: 20 } as const

/** Why a change does nothing. */
export const CHANGE_PROBLEMS: Readonly<Record<ChangeProblem, string>> = {
  refused: 'Não vale mais. Tire para ver o resultado.',
  late: 'Começa depois do período: não muda o resultado.',
}

/** Texts of the simulator. */
export const SIMULATION_TEXTS = {
  title: 'E se?',
  months: 'Período',
  monthCount: (months: number) => `${months} meses`,
  changes: 'O que mudaria',
  explanation: 'Teste uma decisão antes de tomar. Nada aqui é lançado na planilha.',
  noChanges: 'Nenhuma mudança ainda. O resultado abaixo é o que já está a caminho.',
  remove: 'Tirar',
  removeOf: (label: string) => `Tirar ${label}`,
  clear: 'Limpar tudo',
  add: 'Simular',
  purchase: (amount: string, installments: number, date: string) =>
    installments === 1 ? `${amount} em ${date}` : `${amount} em ${installments}x desde ${date}`,
  monthly: (amount: string, from: string, until: string | undefined) =>
    until === undefined
      ? `${amount} por mês desde ${from}`
      : `${amount} por mês, de ${from} até ${until}`,
  recurringChanged: (amount: string, from: string) => `Passa a ${amount} desde ${from}`,
  recurringEnded: (from: string) => `Acaba em ${from}`,
  settlement: (amount: string) => `Quitar hoje por ${amount}`,
  installmentsNote: '1 é à vista.',
  endsNote: 'Vazio para não acabar.',
  newAmount: 'Novo valor',
  endNote: 'Vazio para cancelar.',
  settlementAmount: 'Valor para quitar',
  settlementNote: 'O que pedem hoje pelo que falta, já com o desconto.',
  planOption: (label: string, remaining: string) => `${label} · faltam ${remaining}`,
  noRecurring: 'Nenhum recorrente em Compromissos.',
  noPlans: 'Nenhum parcelamento em aberto.',
  result: 'Resultado',
  current: 'Como está',
  changed: 'Com as mudanças',
  average: 'Sobra por mês',
  lowest: 'Menor saldo',
  final: 'Saldo no fim',
  negative: 'Fica no vermelho em',
  never: 'Nunca',
  measure: 'O que olhar',
  balance: 'Saldo no fim do mês',
  living: (amount: string) => `Conta também ${amount} por mês de gasto do dia a dia.`,
  livingNote:
    'Sem parcelas e recorrentes, que já entram na conta. Vazio para usar a média dos últimos 3 meses.',
  livingTitle: 'Gasto do dia a dia',
  changeLiving: 'Mudar',
  goals: (monthly: string) => `Suas metas pedem ${monthly} por mês.`,
  goalsCovered: 'A sobra cobre esse valor.',
  goalsLate: 'A sobra não cobre esse valor: as metas atrasam.',
  cards: 'Faturas que crescem',
  card: 'Cartão',
  dueOn: 'Vencimento',
} as const
