import { FALLBACK_TEXTS } from '../../constants/fallback'

/** Page shown when another one breaks. It never shows the internal error. */
export function UnexpectedErrorPage() {
  return (
    <div role="alert">
      <h1>{FALLBACK_TEXTS.unexpectedTitle}</h1>
      <p>{FALLBACK_TEXTS.unexpectedDescription}</p>
    </div>
  )
}
