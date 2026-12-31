export const chosenImpl = (event) => () => [...event.target.files]

export const emptyImpl = (event) => () => {
  event.target.value = ''
}
