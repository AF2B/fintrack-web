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
  label: 'Nome',
  icon: 'Ícone',
} as const

/** Field of a form. */
export type FieldName = keyof typeof FIELD_LABELS

/** Texts of the forms. */
export const FORM_TEXTS = {
  save: 'Salvar',
  saving: 'Salvando…',
  cancel: 'Cancelar',
  close: 'Fechar',
  delete: 'Excluir',
  edit: 'Editar',
  confirm: 'Confirmar',
  invalidField: 'Confira este campo.',
  amountHint: 'Ex.: 1.234,56',
} as const
