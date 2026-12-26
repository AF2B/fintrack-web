import { useState } from 'react'

import { SIMULATION_TEXTS } from '../../constants/simulation'
import { useScenario } from '../../hooks/useSimulation'
import { AmountField, readCents } from '../shared/AmountField'
import { Dialog } from '../shared/Dialog'
import { Form, readText } from '../shared/Form'

/** Changes the daily spending of a month. An empty field takes the usual one. */
export function LivingDialog({
  livingCents,
  onClose,
}: {
  readonly livingCents: number
  readonly onClose: () => void
}) {
  const setLiving = useScenario((state) => state.setLiving)
  const [invalid, setInvalid] = useState<readonly string[]>([])

  const submit = (data: FormData) => {
    const typed = readCents(data, 'amount_cents')
    if (typed === undefined) {
      setInvalid(['amount_cents'])
      return
    }
    setLiving(readText(data, 'amount_cents') === '' ? undefined : typed)
    onClose()
  }

  return (
    <Dialog title={SIMULATION_TEXTS.livingTitle} onClose={onClose}>
      <Form
        onSubmit={submit}
        onCancel={onClose}
        isRunning={false}
        failure={undefined}
        submitLabel={SIMULATION_TEXTS.add}
      >
        <AmountField
          name="amount_cents"
          note={SIMULATION_TEXTS.livingNote}
          initial={livingCents}
          optional
          invalid={invalid}
        />
      </Form>
    </Dialog>
  )
}
