export const loadImpl = (name) => () => {
  try {
    return localStorage.getItem(name)
  } catch {
    return null
  }
}

export const saveImpl = (name) => (text) => () => {
  try {
    localStorage.setItem(name, text)
    return true
  } catch {
    return false
  }
}
