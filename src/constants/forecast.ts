/** Texts of what is about to happen with the money. */
export const FORECAST_TEXTS = {
  title: 'Previsão de saldo',
  explanation:
    'Conta o valor inicial das contas, o que já está lançado, as parcelas e os recorrentes. Gasto do dia a dia que ainda não aconteceu não entra.',
  month: 'Mês',
  final: 'Saldo final',
  upcoming: 'Contas a vencer',
  upcomingExplanation: (days: number) => `De hoje até daqui a ${days} dias.`,
  statementOf: (name: string) => `Fatura · ${name}`,
  overdue: 'Vencida',
  notRecorded: 'Recorrente ainda não lançado',
} as const
