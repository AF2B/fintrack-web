/** Name of each field that a person fills, by its name in the services. */
export const FIELD_LABELS = {
  description: 'Descrição',
  category: 'Categoria',
  direction: 'Tipo',
  amount_cents: 'Valor',
  date: 'Data',
  note: 'Nota',
  installments: 'Parcelas',
  day: 'Dia do mês',
  limit_cents: 'Limite do mês',
  label: 'Nome',
  name: 'Nome',
  kind: 'Tipo',
  target_cents: 'Valor alvo',
  saved_cents: 'Acumulado',
  monthly_cents: 'Aporte mensal',
  deadline: 'Prazo',
  icon: 'Ícone',
  account: 'Conta',
  initial_cents: 'Valor inicial',
  closing_day: 'Dia do fechamento',
  due_day: 'Dia do vencimento',
  from: 'De',
  to: 'Para',
  first_month: 'A partir de',
  last_month: 'Último mês',
  recurring: 'Recorrente',
  plan: 'Parcelamento',
  link: 'Link do QR code',
  transaction: 'Lançamento',
} as const

/** Field of a form. */
export type FieldName = keyof typeof FIELD_LABELS

/** What to do about a refused field, where the name alone does not tell. */
export const FIELD_PROBLEMS: Readonly<Partial<Record<FieldName, string>>> = {
  amount_cents: 'Digite um valor de 0,01 até 1 bilhão, como 1.234,56.',
  target_cents: 'Digite um valor de 0,01 até 1 bilhão, como 1.234,56.',
  limit_cents: 'Digite um valor, como 1.234,56.',
  initial_cents: 'Digite um valor, como 1.234,56 ou -1.234,56.',
  to: 'Escolha uma conta diferente da primeira.',
  saved_cents: 'Digite um valor até o alvo.',
  monthly_cents: 'Digite um valor até o que o prazo pede.',
  deadline: 'Escolha o mês atual ou um futuro.',
  first_month: 'Escolha o mês atual ou um futuro.',
  last_month: 'Escolha o primeiro mês ou um depois dele.',
}

/** Texts of the forms. */
export const FORM_TEXTS = {
  removedOption: (name: string) => `${name} (excluída)`,
  save: 'Salvar',
  saving: 'Salvando…',
  cancel: 'Cancelar',
  close: 'Fechar',
  delete: 'Excluir',
  edit: 'Editar',
  confirm: 'Confirmar',
  invalidField: 'Confira este campo.',
  monthHint: 'AAAA-MM',
  amountHint: 'Ex.: 1.234,56',
} as const
