import { SIMULATED_MONTHS, SIMULATION_TEXTS } from '../../constants/simulation'
import { useScenario } from '../../hooks/useSimulation'
import { PageTitle } from '../shared/PageTitle'
import { Picker } from '../shared/Picker'
import { ChangesPanel } from './ChangesPanel'
import { ResultPanels } from './ResultPanels'

/** Tests a decision before it is taken. */
export function SimulationPage() {
  return (
    <>
      <PageTitle actions={<PeriodPicker />}>{SIMULATION_TEXTS.title}</PageTitle>
      <ChangesPanel />
      <ResultPanels />
    </>
  )
}

function PeriodPicker() {
  const { months, setMonths } = useScenario()
  return (
    <Picker
      label={SIMULATION_TEXTS.months}
      value={String(months)}
      options={SIMULATED_MONTHS.map((count) => ({
        value: String(count),
        label: SIMULATION_TEXTS.monthCount(count),
      }))}
      onChoose={(count) => setMonths(Number(count))}
    />
  )
}
