/** Limits that the ledger accepts for a category. */
export const CATEGORY_LIMITS = { label: 40, icon: 16 } as const

/** Texts of the settings. */
export const SETTINGS_TEXTS = {
  familyNote: 'Esta é a conta da família. Apagar ou restaurar aqui muda os dados de todos.',
  title: 'Ajustes',
  categories: 'Categorias',
  addCategory: 'Nova categoria',
  iconHint: '🏷️',
  origin: 'Origem',
  builtIn: 'Do sistema',
  custom: 'Sua',
  remove: 'Remover',
  removeCategoryTitle: 'Remover categoria',
  removeCategoryQuestion: (label: string) =>
    `Remover “${label}”? Os lançamentos antigos continuam com ela.`,
  data: 'Dados',
  backup: 'Fazer backup',
  backupName: 'fintrack-backup.json',
  backupNote:
    'Guarda em um arquivo tudo: lançamentos, comprovantes, contas, histórico, metas e envelopes.',
  restore: 'Restaurar backup',
  restoreNote:
    'Troca TODOS os dados atuais pelos do arquivo: lançamentos, comprovantes, contas, histórico, metas e envelopes. O que o arquivo não tem é apagado. Não dá para desfazer. Aceita também os backups das versões antigas.',
  restoreConfirm: 'Trocar tudo',
  restored: (skipped: number) =>
    skipped === 0
      ? 'Backup restaurado.'
      : `Backup restaurado. ${skipped} rascunho(s) sem dados completos ficaram de fora.`,
  clear: 'Limpar lançamentos',
  clearNote: 'Apaga os lançamentos dos meses abertos, parcelas incluídas. Meses fechados ficam.',
  clearQuestion:
    'Apagar todos os lançamentos dos meses abertos, parcelas incluídas? Não dá para desfazer.',
  clearConfirm: 'Apagar tudo',
} as const
