import { type ReactNode, useId } from 'react'

import styles from './Panel.module.css'

/**
 * Titled part of a page.
 *
 * @param props.actions - what a person does here, beside the title
 */
export function Panel({
  title,
  actions,
  children,
}: {
  readonly title: string
  readonly actions?: ReactNode
  readonly children: ReactNode
}) {
  const titleId = useId()
  return (
    // Takes the focus when the line that a person was on is removed.
    <section aria-labelledby={titleId} tabIndex={-1} className={styles.panel}>
      <div className={styles.header}>
        <h2 id={titleId} className={styles.title}>
          {title}
        </h2>
        {actions !== undefined && <div className={styles.actions}>{actions}</div>}
      </div>
      {children}
    </section>
  )
}
