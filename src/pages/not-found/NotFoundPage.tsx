import { Link } from '@tanstack/react-router'

import { FALLBACK_TEXTS } from '../../constants/fallback'
import { PATHS } from '../../constants/paths'

/** Page of an address that matches no route. */
export function NotFoundPage() {
  return (
    <>
      <h1>{FALLBACK_TEXTS.notFoundTitle}</h1>
      <p>{FALLBACK_TEXTS.notFoundDescription}</p>
      <Link to={PATHS.home}>{FALLBACK_TEXTS.backHome}</Link>
    </>
  )
}
