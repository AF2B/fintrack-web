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
  deleteTitle: 'Excluir conta',
  deleteQuestion: (name: string) =>
    `Excluir a conta “${name}”? Os lançamentos dela continuam na planilha, com o nome dela.`,
  none: 'Sem conta',
  all: 'Todas',
  unknown: 'Conta excluída',
  transfers: 'Transferências',
  transfer: 'Transferir',
  noTransfers:
    'Nenhuma transferência. Passar dinheiro de uma conta para outra não conta como gasto.',
  deleteTransferTitle: 'Excluir transferência',
  deleteTransferQuestion: (from: string, to: string) =>
    `Excluir a transferência de “${from}” para “${to}”? O dinheiro volta para a primeira.`,
  route: (from: string, to: string) => `${from}, ${to}`,
  ofStatement: 'Conta do extrato',
} as const
