import type { ArchiveOrigin } from '../hooks/useHistory'

/** Name of each origin. */
export const ORIGIN_LABELS: Readonly<Record<ArchiveOrigin, string>> = {
  fechamento: 'Mês fechado',
  importacao: 'Arquivo importado',
}

/** Texts of the history. */
export const HISTORY_TEXTS = {
  title: 'Histórico',
  empty: 'Feche um mês ou importe um arquivo para comparar os períodos.',
  totals: 'Total do histórico',
  entries: 'Lançamentos',
  accumulated: 'Saldo acumulado',
  months: 'Mês a mês',
  month: 'Mês',
  years: 'Ano a ano',
  year: 'Ano',
  monthCount: 'Meses',
  monthlyIncome: 'Entradas por mês',
  monthlyExpense: 'Saídas por mês',
  spending: 'Gastos por categoria',
  spendingByMonth: 'Gastos por categoria, mês a mês',
  archives: 'Períodos arquivados',
  period: 'Período',
  registeredOn: 'Registrado em',
  importTitle: 'Importar lançamentos',
  importNote:
    'OFX, Excel, LibreOffice ou CSV, do banco ou feito por você. Uma planilha só precisa de uma coluna de data e uma de valor; se tiver uma coluna Conta, cada lançamento entra na conta com esse nome e conta no saldo dela. Os lançamentos entram só no histórico; para gravar nos meses em aberto, use “Importar extrato”, na Planilha. Um arquivo com o nome de outro já importado toma o lugar dele. Se um arquivo tiver problema, nenhum é gravado.',
  fileName: 'historico.xlsx',
  reportName: 'fintrack-historico.pdf',
  monthReportName: (month: string) => `fintrack-${month}.pdf`,
  monthFileName: (month: string) => `${month}.xlsx`,
  deleteTitle: 'Remover arquivo',
  deleteQuestion: (name: string) =>
    `Remover “${name}” e os seus lançamentos? Não dá para desfazer.`,
  remove: 'Remover',
  clear: 'Limpar histórico',
  clearQuestion:
    'Apagar todos os meses fechados e arquivos importados, com os seus lançamentos? Não dá para desfazer.',
  clearConfirm: 'Apagar tudo',
  close: 'Fechar mês',
  closeQuestion: (month: string) =>
    `Fechar ${month}? Os lançamentos ficam só para leitura até reabrir o mês.`,
  reopen: 'Reabrir mês',
  reopenQuestion: (month: string) =>
    `Reabrir ${month}? Os lançamentos voltam a poder mudar, e o mês sai do histórico.`,
} as const
