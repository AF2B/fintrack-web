/** The browser only tells about the moves that a person makes with its own buttons. */
export const go = (address) => () => {
  history.pushState(null, '', address)
  window.dispatchEvent(new PopStateEvent('popstate'))
  window.scrollTo(0, 0)
}
