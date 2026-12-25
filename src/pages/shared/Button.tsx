import type { ButtonHTMLAttributes } from 'react'

import styles from './Button.module.css'

/** Weight of a button on the page. */
export type ButtonKind = 'primary' | 'secondary' | 'danger' | 'quiet'

type ButtonProps = ButtonHTMLAttributes<HTMLButtonElement> & { readonly kind?: ButtonKind }

/**
 * Button of the design system. It never submits a form unless `type` says so.
 *
 * @param props.kind - `secondary` when missing
 */
export function Button({ kind = 'secondary', type = 'button', ...rest }: ButtonProps) {
  // oxlint-disable-next-line react/button-has-type -- the type has a safe default
  return <button type={type} className={`${styles.button} ${styles[kind]}`} {...rest} />
}
