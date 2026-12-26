import { FORM_TEXTS } from '../../constants/fields'

/**
 * Names an option of a list. One that was removed says so: another one may have the
 * same name now.
 *
 * @param name - name that a person gave
 * @param isRemoved - whether it only serves what already uses it
 */
export function optionName(name: string, isRemoved: boolean): string {
  return isRemoved ? FORM_TEXTS.removedOption(name) : name
}
