/** How many lines the review adds to the screen at a time. */
export const REVIEW_PAGE_SIZE = 100

/** Texts of the entries that come from a file. */
export const BATCH_TEXTS = {
  import: 'Importar extrato',
  title: 'Importar para os meses em aberto',
  note: 'OFX, Excel, LibreOffice ou CSV, do banco ou feito por você. Uma planilha só precisa de uma coluna de data e uma de valor; se tiver uma coluna Conta, cada lançamento vai para a conta com esse nome. Você confere tudo antes de gravar.',
  review: 'Conferir',
  reviewTitle: 'Conferir lançamentos',
  reviewNote: 'Trocar uma categoria vale para todos os que têm a mesma descrição.',
  unknownAccounts: 'O arquivo cita contas que você ainda não tem. Uma conta nova começa com zero.',
  createAccount: (name: string) => `Criar a conta ${name}`,
  repeated: (count: number) =>
    count === 1
      ? '1 parece já lançado e ficou desmarcado.'
      : `${count} parecem já lançados e ficaram desmarcados.`,
  closed: (count: number) =>
    count === 1
      ? '1 é de um mês fechado. Reabra o mês para importar.'
      : `${count} são de meses fechados. Reabra o mês para importar.`,
  all: 'Marcar todos',
  chosen: 'Importar',
  choose: (description: string, date: string) => `Importar ${description}, ${date}`,
  categoryOf: (description: string, date: string) => `Categoria de ${description}, ${date}`,
  repeats: (description: string) => `Já lançado: ${description}`,
  closedMonth: 'Mês fechado',
  more: (count: number) => `Mostrar mais ${count}`,
  count: (chosen: number, total: number) => `${chosen} de ${total} marcados`,
  save: (count: number) => (count === 1 ? 'Gravar 1 lançamento' : `Gravar ${count} lançamentos`),
} as const
