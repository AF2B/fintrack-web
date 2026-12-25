import { CATEGORY_LIMITS, SETTINGS_TEXTS } from '../../constants/settings'
import { useCreateCategory } from '../../hooks/useCategories'
import { Dialog } from '../shared/Dialog'
import { Field, Form, readText } from '../shared/Form'

/** Creates a category. */
export function CategoryDialog({ onClose }: { readonly onClose: () => void }) {
  const create = useCreateCategory()
  const invalid = create.failure?.fields ?? []
  return (
    <Dialog title={SETTINGS_TEXTS.addCategory} onClose={onClose}>
      <Form
        onSubmit={(data) =>
          create.run({ label: readText(data, 'label'), icon: readText(data, 'icon') }, onClose)
        }
        onCancel={onClose}
        isRunning={create.isRunning}
        failure={create.failure}
      >
        <Field name="label" invalid={invalid}>
          {(control) => <input {...control} required maxLength={CATEGORY_LIMITS.label} />}
        </Field>
        <Field name="icon" invalid={invalid}>
          {(control) => (
            <input
              {...control}
              maxLength={CATEGORY_LIMITS.icon}
              placeholder={SETTINGS_TEXTS.iconHint}
            />
          )}
        </Field>
      </Form>
    </Dialog>
  )
}
