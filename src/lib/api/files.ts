/** Name of the field that carries the files. */
const FILES_FIELD = 'files'

/** Packs files as the services receive them. */
export function filesForm(files: readonly File[]): FormData {
  const form = new FormData()
  for (const file of files) {
    form.append(FILES_FIELD, file)
  }
  return form
}
