/** How many categories the comparison shows. */
export const HIGHLIGHTED_CHANGES = 5

/** Texts of the comparison with the month before. */
export const CHANGE_TEXTS = {
  title: 'O que mudou',
  thisMonth: 'Este mês',
  previousMonth: 'Mês anterior',
  difference: 'Diferença',
  more: (amount: string, month: string) => `Você gastou ${amount} a mais que em ${month}.`,
  less: (amount: string, month: string) => `Você gastou ${amount} a menos que em ${month}.`,
  same: (month: string) => `Você gastou o mesmo que em ${month}.`,
  until: (day: number) => `Os dois meses contam só até o dia ${day}.`,
} as const
