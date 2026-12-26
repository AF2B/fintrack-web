import type { Meta, StoryObj } from '@storybook/react-vite'

import { formatCents } from '../../lib/format'
import { LineChart } from './LineChart'

const meta = {
  component: LineChart,
  args: {
    label: 'Saldo',
    moment: 'Data',
    format: formatCents,
    points: [
      { position: 1, value: 500_000, label: '01/04/2026' },
      { position: 6, value: 350_000, label: '06/04/2026' },
      { position: 20, value: -40_000, label: '20/04/2026' },
      { position: 30, value: 120_000, label: '30/04/2026' },
    ],
  },
} satisfies Meta<typeof LineChart>

export default meta

type Story = StoryObj<typeof meta>

export const BelowZero: Story = {}

export const ComparedWithBefore: Story = {
  args: { before: { label: 'Antes', values: [500_000, 400_000, 180_000, 300_000] } },
}

export const SinglePoint: Story = {
  args: { points: [{ position: 1, value: 500_000, label: '01/04/2026' }] },
}
