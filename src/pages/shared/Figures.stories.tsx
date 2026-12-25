import type { Meta, StoryObj } from '@storybook/react-vite'

import { Figures } from './Figures'

const meta = {
  component: Figures,
  args: {
    label: 'Resumo',
    figures: [
      { label: 'Saldo', value: 'R$ 3.166,67' },
      { label: 'Entradas', value: 'R$ 5.000,00' },
      { label: 'Saídas', value: 'R$ 1.833,33' },
    ],
  },
} satisfies Meta<typeof Figures>

export default meta

type Story = StoryObj<typeof meta>

export const Summary: Story = {}
