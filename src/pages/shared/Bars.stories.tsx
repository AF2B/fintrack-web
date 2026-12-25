import type { Meta, StoryObj } from '@storybook/react-vite'

import { Bars } from './Bars'

const meta = {
  component: Bars,
  args: {
    bars: [
      { key: 'a', label: 'Moradia', value: 'R$ 1.500,00', shareBp: 8_200 },
      { key: 'b', label: 'Lazer', value: 'R$ 330,00', shareBp: 1_800 },
    ],
  },
} satisfies Meta<typeof Bars>

export default meta

type Story = StoryObj<typeof meta>

export const Shares: Story = {}

export const OverTheLimit: Story = {
  args: {
    bars: [{ key: 'a', label: 'Moradia', value: '112%', shareBp: 11_200, isOver: true }],
  },
}
