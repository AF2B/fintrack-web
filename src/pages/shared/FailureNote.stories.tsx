import type { Meta, StoryObj } from '@storybook/react-vite'

import { FailureNote } from './FailureNote'

const meta = {
  component: FailureNote,
  args: {
    failure: {
      message: 'Um dos serviços não respondeu.',
      code: undefined,
      requestId: '01a2a7c3-347e-7a42-9fc8-8a14e124e088',
      fields: [],
      lines: [],
    },
  },
} satisfies Meta<typeof FailureNote>

export default meta

type Story = StoryObj<typeof meta>

export const WithRetry: Story = { args: { retry: () => undefined } }

export const WithoutRetry: Story = {}

export const RefusedFile: Story = {
  args: {
    failure: {
      message: 'O arquivo tem linhas com problema.',
      code: undefined,
      requestId: undefined,
      fields: [],
      lines: [{ source: 'Metas', line: 4, column: 'Valor alvo' }],
    },
  },
}
