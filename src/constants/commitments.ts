/** How many times a purchase can be split. */
export const INSTALLMENT_LIMITS = { min: 2, max: 120 } as const

/** Days that a recurring entry can have. */
export const DAY_LIMITS = { min: 1, max: 31 } as const

/** Texts of what is already promised for the next months. */
export const COMMITMENT_TEXTS = {
  title: 'Compromissos',
  plans: 'Parcelamentos',
  addPlan: 'Nova compra parcelada',
  noPlans: 'Nenhum parcelamento em aberto.',
  totals: 'Total comprometido',
  committed: 'Falta pagar',
  committedSoon: (months: number) => `Próximos ${months} meses`,
  totalAmount: 'Valor total',
  firstDate: 'Primeira parcela',
  next: 'Próxima',
  remaining: 'Restante',
  paid: (paid: number, count: number) => `${paid} de ${count} pagas`,
  anticipate: 'Antecipar',
  anticipateTitle: 'Antecipar parcela',
  anticipateQuestion: (description: string) =>
    `Trazer a próxima parcela de “${description}” para hoje?`,
  settle: 'Quitar',
  settleTitle: 'Quitar parcelamento',
  settleQuestion: (description: string) =>
    `Lançar hoje tudo o que falta de “${description}”? Não dá para desfazer.`,
  deletePlanTitle: 'Excluir parcelamento',
  deletePlanQuestion: (description: string) =>
    `Excluir “${description}” e as suas parcelas? Não dá para desfazer.`,
  recurring: 'Recorrentes',
  addRecurring: 'Novo recorrente',
  everyMonth: 'Todo mês',
  comesIn: 'Entra por mês',
  goesOut: 'Sai por mês',
  isLeft: 'Sobra por mês',
  repeat: 'Repetir todo mês',
  repeatNote:
    'Fica em Compromissos, para lançar nos próximos meses. O lançamento deste mês continua como está.',
  editRecurring: 'Editar recorrente',
  noRecurring: 'Nenhum lançamento recorrente.',
  day: (day: number) => `Dia ${day}`,
  lastMonth: 'Último mês',
  never: 'Nunca',
  apply: 'Lançar',
  applyAll: 'Lançar todos no mês',
  applied: (count: number) =>
    count === 0
      ? 'O mês já tinha todos os recorrentes.'
      : `${count} ${count === 1 ? 'lançamento criado' : 'lançamentos criados'}.`,
  deleteRecurringTitle: 'Excluir recorrente',
  deleteRecurringQuestion: (description: string) =>
    `Excluir “${description}”? Os lançamentos já criados continuam.`,
} as const
