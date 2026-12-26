import { type FormEvent, type ReactNode, useId } from 'react'

import { FIELD_LABELS, FIELD_PROBLEMS, type FieldName, FORM_TEXTS } from '../../constants/fields'
import type { Failure } from '../../hooks/useRemote'
import { Button } from './Button'
import { FailureNote } from './FailureNote'
import styles from './Form.module.css'

/** Attributes that tie a control to its label and to its problem. */
export type ControlProps = {
  readonly id: string
  readonly name: string
  readonly 'aria-invalid': boolean
  readonly 'aria-describedby': string | undefined
}

/**
 * Label, control and problem of a field.
 *
 * @param props.name - name in the services, which also names the problem
 * @param props.label - replaces the usual label of the field
 * @param props.invalid - names of the refused fields
 * @param props.children - draws the control
 */
export function Field({
  name,
  label = FIELD_LABELS[name],
  invalid,
  children,
}: {
  readonly name: FieldName
  readonly label?: string | undefined
  readonly invalid: readonly string[]
  readonly children: (control: ControlProps) => ReactNode
}) {
  const id = useId()
  const problemId = `${id}-problem`
  const isInvalid = invalid.includes(name)
  return (
    <div className={styles.field}>
      <label htmlFor={id}>{label}</label>
      {children({
        id,
        name,
        'aria-invalid': isInvalid,
        'aria-describedby': isInvalid ? problemId : undefined,
      })}
      {isInvalid && (
        <span id={problemId} className={styles.problem}>
          {FIELD_PROBLEMS[name] ?? FORM_TEXTS.invalidField}
        </span>
      )}
    </div>
  )
}

/**
 * Form of a dialog, with its failure and its buttons.
 *
 * @param props.onSubmit - receives what was typed
 * @param props.isRunning - blocks a second submission
 * @param props.action - button that does something else, before the usual ones
 */
export function Form({
  onSubmit,
  onCancel,
  isRunning,
  failure,
  action,
  children,
}: {
  readonly onSubmit: (data: FormData) => void
  readonly onCancel: () => void
  readonly isRunning: boolean
  readonly failure: Failure | undefined
  readonly action?: ReactNode
  readonly children: ReactNode
}) {
  const submit = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault()
    onSubmit(new FormData(event.currentTarget))
  }
  return (
    <form onSubmit={submit} className={styles.form}>
      <div className={styles.fields}>{children}</div>
      {failure !== undefined && <FailureNote failure={failure} />}
      <div className={styles.buttons}>
        {action}
        <Button onClick={onCancel}>{FORM_TEXTS.cancel}</Button>
        <Button kind="primary" type="submit" disabled={isRunning}>
          {isRunning ? FORM_TEXTS.saving : FORM_TEXTS.save}
        </Button>
      </div>
    </form>
  )
}

/** Reads a text field of a submitted form. */
export function readText(data: FormData, name: FieldName): string {
  const value = data.get(name)
  return typeof value === 'string' ? value.trim() : ''
}
