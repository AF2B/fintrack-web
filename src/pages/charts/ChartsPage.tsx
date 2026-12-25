import { CHART_TEXTS } from '../../constants/charts'
import { FIELD_LABELS } from '../../constants/fields'
import { HOME_TEXTS } from '../../constants/home'
import { type Category, useCategories } from '../../hooks/useCategories'
import { type MonthSelection, useMonth } from '../../hooks/useMonth'
import { type Sheet, type Summary, useSheet } from '../../hooks/useTransactions'
import { formatCents, formatDate } from '../../lib/format'
import { type Bar, Bars } from '../shared/Bars'
import { LineChart } from '../shared/LineChart'
import { Loaded } from '../shared/Loaded'
import { MonthPicker } from '../shared/MonthPicker'
import { PageTitle } from '../shared/PageTitle'
import { Panel } from '../shared/Panel'
import { spendingBars } from '../shared/spendingBars'
import table from '../shared/Table.module.css'

const FULL_BP = 10_000

/** Month in charts. */
export function ChartsPage() {
  const month = useMonth()
  return <Loaded remote={month}>{(selection) => <MonthCharts selection={selection} />}</Loaded>
}

function MonthCharts({ selection }: { readonly selection: MonthSelection }) {
  const categories = useCategories()
  const sheet = useSheet(selection.month)
  return (
    <>
      <PageTitle actions={<MonthPicker selection={selection} />}>{CHART_TEXTS.title}</PageTitle>
      <Loaded remote={categories}>
        {(list) => (
          <Loaded remote={sheet}>{(data) => <Charts sheet={data} categories={list} />}</Loaded>
        )}
      </Loaded>
    </>
  )
}

function Charts({
  sheet,
  categories,
}: {
  readonly sheet: Sheet
  readonly categories: readonly Category[]
}) {
  if (sheet.count === 0) {
    return <p className={table.empty}>{CHART_TEXTS.empty}</p>
  }
  return (
    <>
      <Panel title={CHART_TEXTS.balance}>
        <LineChart
          label={HOME_TEXTS.balance}
          moment={FIELD_LABELS.date}
          format={formatCents}
          points={sheet.balance.map(({ date, balanceCents }) => ({
            position: Date.parse(date),
            value: balanceCents,
            label: formatDate(date),
          }))}
        />
      </Panel>
      <Panel title={CHART_TEXTS.spending}>
        {sheet.spending.length === 0 ? (
          <p className={table.empty}>{HOME_TEXTS.noSpending}</p>
        ) : (
          <Bars bars={spendingBars(sheet.spending, categories)} />
        )}
      </Panel>
      <Panel title={CHART_TEXTS.flow}>
        <Bars bars={flowBars(sheet.summary)} />
      </Panel>
    </>
  )
}

/** Compares income and expenses: the larger one fills the line. */
function flowBars({ incomeCents, expenseCents }: Summary): readonly Bar[] {
  const largest = Math.max(incomeCents, expenseCents)
  const toBar = (label: string, cents: number): Bar => ({
    key: label,
    label,
    value: formatCents(cents),
    shareBp: (cents / largest) * FULL_BP,
  })
  return [toBar(HOME_TEXTS.income, incomeCents), toBar(HOME_TEXTS.expense, expenseCents)]
}
