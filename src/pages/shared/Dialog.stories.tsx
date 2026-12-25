import type { Meta, StoryObj } from '@storybook/react-vite'

import { Dialog } from './Dialog'

const meta = {
  component: Dialog,
  args: { title: 'Novo lançamento', onClose: () => undefined, children: 'Conteúdo' },
} satisfies Meta<typeof Dialog>

export default meta

type Story = StoryObj<typeof meta>

export const Open: Story = {}

export const Wide: Story = { args: { size: 'wide' } }
