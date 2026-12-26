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
 * @param props.note - tells more about the value; a problem takes its place
 * @param props.invalid - names of the refused fields
 * @param props.children - draws the control
 */
export function Field({
  name,
  label = FIELD_LABELS[name],
  note,
  invalid,
  children,
}: {
  readonly name: FieldName
  readonly label?: string | undefined
  readonly note?: string | undefined
  readonly invalid: readonly string[]
  readonly children: (control: ControlProps) => ReactNode
}) {
  const id = useId()
  const noteId = `${id}-note`
  const isInvalid = invalid.includes(name)
  const problem = isInvalid ? (FIELD_PROBLEMS[name] ?? FORM_TEXTS.invalidField) : undefined
  const shown = problem ?? note
  return (
    <div className={styles.field}>
      <label htmlFor={id}>{label}</label>
      {children({
        id,
        name,
        'aria-invalid': isInvalid,
        'aria-describedby': shown === undefined ? undefined : noteId,
      })}
      {shown !== undefined && (
        <span id={noteId} className={isInvalid ? styles.problem : styles.note}>
          {shown}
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
 * @param props.submitLabel - replaces the usual text of the button that submits
 * @param props.action - button that does something else, before the usual ones
 */
export function Form({
  onSubmit,
  onCancel,
  isRunning,
  failure,
  submitLabel = FORM_TEXTS.save,
  action,
  children,
}: {
  readonly onSubmit: (data: FormData) => void
  readonly onCancel: () => void
  readonly isRunning: boolean
  readonly failure: Failure | undefined
  readonly submitLabel?: string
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
          {isRunning ? FORM_TEXTS.saving : submitLabel}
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
