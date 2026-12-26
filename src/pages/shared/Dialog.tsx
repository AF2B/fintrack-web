import { type ReactNode, useId, useLayoutEffect, useRef } from 'react'

import styles from './Dialog.module.css'

/**
 * Window over the page. It stays open while it is rendered.
 *
 * @param props.size - `wide` fits a table
 * @param props.onClose - called when a person leaves, with Esc included
 */
export function Dialog({
  title,
  size = 'normal',
  onClose,
  children,
}: {
  readonly title: string
  readonly size?: 'normal' | 'wide'
  readonly onClose: () => void
  readonly children: ReactNode
}) {
  const dialog = useRef<HTMLDialogElement>(null)
  const titleId = useId()

  // Only showModal keeps the keyboard inside and the page behind out of reach. A
  // layout effect closes the window while it is still on the page: the browser then
  // gives the focus back to the button that opened it.
  useLayoutEffect(() => {
    const element = dialog.current
    element?.showModal()
    return () => element?.close()
  }, [])

  return (
    <dialog
      ref={dialog}
      tabIndex={-1} // takes the focus of a line that leaves, see useFocusHeir
      aria-labelledby={titleId}
      className={`${styles.dialog} ${styles[size]}`}
      onCancel={(event) => {
        // A file field sends the same event when nothing is chosen.
        if (event.target !== event.currentTarget) {
          return
        }
        event.preventDefault()
        onClose()
      }}
    >
      <h2 id={titleId} className={styles.title}>
        {title}
      </h2>
      {children}
    </dialog>
  )
}
