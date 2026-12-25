/** Texts of the files that prove the entries. */
export const RECEIPT_TEXTS = {
  title: 'Comprovante',
  of: (description: string) => `Comprovante de ${description}`,
  view: 'Ver comprovante',
  viewOf: (description: string) => `Ver comprovante de ${description}`,
  note: (description: string) =>
    `Uma foto ou um PDF de até 2 MB para “${description}”. Fotos grandes são reduzidas.`,
  replace: 'Enviar outro troca o atual.',
  remove: 'Remover',
  removeQuestion: 'Remover o comprovante? Não dá para desfazer.',
  refused: 'O arquivo não é uma foto (JPEG, PNG ou WebP) nem um PDF.',
} as const
