import { type ReactNode, useId, useLayoutEffect, useRef } from 'react'

import styles from './Dialog.module.css'

/**
 * Window over the page. It stays open while it is rendered.
 *
 * @param props.onClose - called when a person leaves, with Esc included
 */
export function Dialog({
  title,
  onClose,
  children,
}: {
  readonly title: string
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
      aria-labelledby={titleId}
      className={styles.dialog}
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
