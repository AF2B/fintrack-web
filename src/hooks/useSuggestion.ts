import { useRef } from 'react'

import { fetchSuggestion, type Suggestion } from '../lib/api/suggestion'

export type { Suggestion }

/**
 * Asks what an entry probably is when a person finishes its description. It only
 * helps: a request that fails changes nothing, and the last description wins.
 *
 * @param apply - receives the suggestion
 */
export function useSuggestion(apply: (suggestion: Suggestion) => void) {
  const last = useRef({ description: '', request: new AbortController() })
  return (description: string) => {
    if (description === last.current.description) {
      return
    }
    last.current.request.abort()
    const request = new AbortController()
    last.current = { description, request }
    if (description === '') {
      return
    }
    fetchSuggestion(description, request.signal).then(
      (suggestion) => {
        if (suggestion !== undefined && !request.signal.aborted) {
          apply(suggestion)
        }
      },
      () => undefined,
    )
  }
}
