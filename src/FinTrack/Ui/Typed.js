/** Reads the fields of a form. Files are left out: they are not text. */
export const readImpl = (form) => () =>
  Object.fromEntries([...new FormData(form)].filter(([, value]) => typeof value === 'string'))
