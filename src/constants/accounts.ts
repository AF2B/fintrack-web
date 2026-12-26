/** Limits that the ledger accepts. */
export const ACCOUNT_LIMITS = { name: 40 } as const

/** Accounts that a transfer needs. */
export const TRANSFER_ACCOUNTS = 2

/** Texts of the accounts and of the transfers. */
export const ACCOUNT_TEXTS = {
  title: 'Contas',
  accounts: 'Onde está o dinheiro',
  add: 'Nova conta',
  edit: 'Editar conta',
  empty:
    'Nenhuma conta. Crie uma para cada lugar onde você guarda dinheiro, como o banco e a carteira.',
  note: 'O saldo é o de hoje. Lançamentos sem conta não entram em nenhum deles.',
  balance: 'Saldo hoje',
  initial: 'Valor inicial',
  initialHint: 'Antes do primeiro lançamento. Use - se devia',
  isCard: 'É um cartão de crédito',
  cardDays: (closingDay: number, dueDay: number) =>
    `Cartão · fecha dia ${closingDay}, vence dia ${dueDay}`,
  statementsOf: (name: string) => `Faturas · ${name}`,
  entries: 'Lançamentos',
  entriesOf: (dueOn: string) => `Lançamentos da fatura de ${dueOn}`,
  statementNote:
    'Compra no dia do fechamento entra na fatura seguinte. Pagar é uma transferência para o cartão: não conta como gasto de novo, e cobre primeiro a fatura mais antiga.',
  closesOn: 'Fecha em',
  dueOn: 'Vence em',
  state: 'Situação',
  closed: 'Fechada',
  paid: 'Paga',
  scheduled: 'Pagamento agendado',
  scheduledPart: (amount: string) => `${amount} agendados`,
  carried: (amount: string) => `Mais ${amount} de antes destas faturas`,
  remaining: (amount: string) => `Falta ${amount}`,
  open: 'Aberta',
  next: 'Futura',
  pay: 'Pagar',
  payOf: (dueOn: string) => `Pagar a fatura de ${dueOn}`,
  deleteTitle: 'Excluir conta',
  deleteQuestion: (name: string) =>
    `Excluir a conta “${name}”? Os lançamentos dela continuam na planilha, com o nome dela.`,
  none: 'Sem conta',
  all: 'Todas',
  unknown: 'Conta excluída',
  transfers: 'Transferências',
  transfer: 'Transferir',
  editTransfer: 'Editar transferência',
  noTransfers:
    'Nenhuma transferência. Passar dinheiro de uma conta para outra não conta como gasto.',
  deleteTransferTitle: 'Excluir transferência',
  deleteTransferQuestion: (from: string, to: string) =>
    `Excluir a transferência de “${from}” para “${to}”? O dinheiro volta para a primeira.`,
  route: (from: string, to: string) => `${from}, ${to}`,
  ofStatement: 'Conta do extrato',
  fromFile: 'A que está no arquivo',
} as const
