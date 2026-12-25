import { SETTINGS_TEXTS } from '../../constants/settings'
import { PageTitle } from '../shared/PageTitle'
import { CategoriesPanel } from './CategoriesPanel'
import { DataPanel } from './DataPanel'

/** What a person adjusts once in a while. */
export function SettingsPage() {
  return (
    <>
      <PageTitle>{SETTINGS_TEXTS.title}</PageTitle>
      <CategoriesPanel />
      <DataPanel />
    </>
  )
}
