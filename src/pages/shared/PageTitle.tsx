import type { ReactNode } from 'react'

import styles from './PageTitle.module.css'

/** Name of a page, with what a person does on the whole page beside it. */
export function PageTitle({
  children,
  actions,
}: {
  readonly children: ReactNode
  readonly actions?: ReactNode
}) {
  return (
    <div className={styles.row}>
      <h1 className={styles.title}>{children}</h1>
      {actions !== undefined && <div className={styles.actions}>{actions}</div>}
    </div>
  )
}
