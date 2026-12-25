/** Texts of the files that go out and come in. */
export const FILE_TEXTS = {
  preparing: 'Preparando…',
  send: 'Enviar',
  sending: 'Enviando…',
  file: 'Arquivo',
  exportSheet: 'Exportar Excel',
  importSheet: 'Importar planilha',
  report: 'Relatório PDF',
} as const

/** Files that the services read. */
export const FILE_KINDS = {
  sheet: '.xlsx,.xlsm,.xls,.csv,.tsv,.txt',
  backup: '.json,.edn',
} as const
