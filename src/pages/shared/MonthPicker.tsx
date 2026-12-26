import { HOME_TEXTS } from '../../constants/home'
import { type MonthSelection, useMonthChoice } from '../../hooks/useMonth'
import { formatMonth } from '../../lib/format'
import { Picker } from './Picker'

/** Chooses the month of every page. */
export function MonthPicker({ selection }: { readonly selection: MonthSelection }) {
  const choose = useMonthChoice((state) => state.choose)
  return (
    <Picker
      label={HOME_TEXTS.month}
      value={selection.month}
      options={selection.months.map((month) => ({ value: month, label: formatMonth(month) }))}
      onChoose={choose}
    />
  )
}
