import { useState } from 'react'

import {
  CHANGE_LABELS,
  CHANGE_LIMITS,
  CHANGE_PROBLEMS,
  SIMULATION_TEXTS,
} from '../../constants/simulation'
import {
  type ChangeKind,
  type ListedChange,
  useListedChanges,
  useScenario,
} from '../../hooks/useSimulation'
import { Button } from '../shared/Button'
import { Panel } from '../shared/Panel'
import { ChangeDialog } from './ChangeDialog'
import styles from './ChangesPanel.module.css'
import { describeChange } from './describeChange'

const CHANGE_KINDS = ['purchase', 'monthly', 'recurring', 'settlement'] as const

/** What a person thinks of doing, one change at a time. */
export function ChangesPanel() {
  const [adding, setAdding] = useState<ChangeKind>()
  const clear = useScenario((state) => state.clear)
  const changes = useListedChanges()
  const isFull = (kind: ChangeKind) =>
    changes.filter(({ change }) => change.kind === kind).length >= CHANGE_LIMITS.ofKind
  return (
    <Panel
      title={SIMULATION_TEXTS.changes}
      actions={
        changes.length > 0 && (
          <Button kind="quiet" onClick={clear}>
            {SIMULATION_TEXTS.clear}
          </Button>
        )
      }
    >
      <p className={styles.explanation}>{SIMULATION_TEXTS.explanation}</p>
      <div className={styles.kinds}>
        {CHANGE_KINDS.map((kind) => (
          <Button key={kind} disabled={isFull(kind)} onClick={() => setAdding(kind)}>
            {CHANGE_LABELS[kind]}
          </Button>
        ))}
      </div>
      {changes.length === 0 ? (
        <p>{SIMULATION_TEXTS.noChanges}</p>
      ) : (
        <ul className={styles.changes}>
          {changes.map((change) => (
            <ChangeLine key={change.id} change={change} />
          ))}
        </ul>
      )}
      {adding !== undefined && <ChangeDialog kind={adding} onClose={() => setAdding(undefined)} />}
    </Panel>
  )
}

function ChangeLine({ change: { id, label, change, problem } }: { readonly change: ListedChange }) {
  const remove = useScenario((state) => state.remove)
  return (
    <li>
      <strong>{label}</strong>
      <span className={styles.effect}>{describeChange(change)}</span>
      {problem !== undefined && <span className={styles.problem}>{CHANGE_PROBLEMS[problem]}</span>}
      <Button kind="quiet" aria-label={SIMULATION_TEXTS.removeOf(label)} onClick={() => remove(id)}>
        {SIMULATION_TEXTS.remove}
      </Button>
    </li>
  )
}
