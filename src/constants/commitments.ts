/** How many times a purchase can be split. */
export const INSTALLMENT_LIMITS = { min: 2, max: 120 } as const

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
} as const
